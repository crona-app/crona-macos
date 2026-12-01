import XCTest
@testable import crona

@MainActor
final class ReviewAlignmentTests: DaemonTestCase {
    private let range = ReviewRange(start: "2001-02-01", end: "2001-02-03", previousStart: "2001-01-29", previousEnd: "2001-01-31")

    func testSummariesUseDaemonAveragesAndPreviousFailureDoesNotEraseCurrent() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        transport.alignmentSummaries["2001-02-01:2001-02-03"] = DayAlignmentFixtures.summaryJSON(start: range.start, end: range.end, score: 50)
        transport.alignmentSummaries["2001-01-29:2001-01-31"] = DayAlignmentFixtures.summaryJSON(start: range.previousStart, end: range.previousEnd, score: 25, algorithm: "future_algorithm")
        let model = ReviewAlignmentModel(connection: connection, reconcileSettings: { true })
        model.setVisible(true)
        await model.refresh(range: range)
        XCTAssertEqual(model.currentScore, 50)
        XCTAssertNil(model.comparisonDelta)
        guard case .failed = model.previousSummaryState else { return XCTFail("Expected previous failure") }
        XCTAssertFalse(transport.methods.contains("dashboard.focus_score_range"))
        transport.alignmentSummaries["2001-01-29:2001-01-31"] = DayAlignmentFixtures.summaryJSON(start: range.previousStart, end: range.previousEnd, score: 25)
        await model.refresh(range: range)
        XCTAssertEqual(model.comparisonDelta, 25)
    }

    func testLateRangeAndHiddenReviewCannotPublishOldData() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let model = ReviewAlignmentModel(connection: connection, reconcileSettings: { true })
        model.setVisible(true)
        transport.heldRequestKeys.insert("dashboard.day_alignment:2001-02-01")
        let old = Task { await model.refresh(range: range) }
        await waitForIssueCreator { transport.requests.contains { $0.method == "dashboard.day_alignment" && $0.params["start"]?.stringValue == self.range.start } }
        let newer = ReviewRange(start: "2001-01-01", end: "2001-01-03", previousStart: "2000-12-29", previousEnd: "2000-12-31")
        await model.refresh(range: newer)
        transport.releaseRequests("dashboard.day_alignment:2001-02-01")
        await old.value
        XCTAssertEqual(model.loadedRange, newer)
        XCTAssertEqual(model.summaryState.value?.startDate, newer.start)
        model.setVisible(false)
        XCTAssertNil(model.summaryState.value)
    }

    func testPeriodRoundingIsNotRecomputedFromRoundedDayScores() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        transport.alignmentDays[range.start] = DayAlignmentFixtures.dayJSON(date: range.start, score: 1, plan: 0, rhythm: 1)
        transport.alignmentDays["2001-02-02"] = DayAlignmentFixtures.dayJSON(date: "2001-02-02", score: 2, plan: 1, rhythm: 2)
        transport.alignmentSummaries["2001-02-01:2001-02-03"] = DayAlignmentFixtures.summaryJSON(start: range.start, end: range.end, score: 1)
        let model = ReviewAlignmentModel(connection: connection, reconcileSettings: { true })
        model.setVisible(true)
        await model.refresh(range: range)
        XCTAssertEqual(model.currentScore, 1)
    }
}
