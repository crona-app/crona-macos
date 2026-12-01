import XCTest
@testable import crona

@MainActor
final class DayAlignmentProtocolTests: DaemonTestCase {
    func testAlignmentDecodesZeroSeparatelyFromNullAndUnknownStates() throws {
        XCTAssertEqual(try DayAlignmentFixtures.day(score: 0).score, 0)
        let partial = try DayAlignmentFixtures.day(score: nil, rhythm: nil, status: "partial",
            reasons: ["missing_boundaries"], complete: false)
        XCTAssertNil(partial.score)
        XCTAssertNil(partial.rhythmPercent)
        XCTAssertEqual(partial.planPercent, 75)
        XCTAssertFalse(partial.workDataComplete)
        XCTAssertEqual(try DayAlignmentFixtures.day(status: "new_status", reasons: ["new_reason"]).status.rawValue, "new_status")
        let overlap = try DayAlignmentFixtures.day(reasons: ["overlap_counted_once"])
        XCTAssertEqual(overlap.score, 88)
        XCTAssertTrue(overlap.workDataComplete)
    }

    func testSummaryDecodesNullReasonsAndRequiredFields() throws {
        let data = try JSONSerialization.data(withJSONObject: DayAlignmentFixtures.summaryJSON())
        let summary = try JSONDecoder().decode(CronaDayAlignmentSummary.self, from: data)
        XCTAssertEqual(summary.algorithmVersion, "day_alignment_v2")
        XCTAssertTrue(summary.reasons.isEmpty)
        XCTAssertEqual(summary.assessedDays, 1)
        XCTAssertEqual(summary.boundaryBasis, "current_settings")
        XCTAssertFalse(summary.provisional)
        var missing = DayAlignmentFixtures.dayJSON()
        missing["workDataComplete"] = nil
        XCTAssertThrowsError(try JSONDecoder().decode(CronaDayAlignmentDay.self,
            from: JSONSerialization.data(withJSONObject: missing)))
    }

    func testAlignmentMethodsSendDateOnlyEnvelopesAndPropagateErrors() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        transport.libraryFixtures["dashboard.day_alignment_range"] = [DayAlignmentFixtures.dayJSON()]
        transport.libraryFixtures["dashboard.day_alignment"] = DayAlignmentFixtures.summaryJSON()
        let days = try await connection.withClient { try await $0.dayAlignmentRange(start: "2001-02-03", end: "2001-02-03") }
        XCTAssertEqual(days.first?.score, 88)
        let summary = try await connection.withClient { try await $0.dayAlignmentSummary(start: "2001-02-03", end: "2001-02-03") }
        XCTAssertEqual(summary.score, 88)
        for request in transport.requests.filter({ $0.method.hasPrefix("dashboard.day_alignment") }) {
            XCTAssertEqual(Set(request.params.keys), ["start", "end"])
        }
        transport.failedLibraryMethods.insert("dashboard.day_alignment_range")
        do {
            _ = try await connection.withClient { try await $0.dayAlignmentRange(start: "2001-02-03", end: "2001-02-03") }
            XCTFail("Expected failure")
        } catch {}
    }
}
