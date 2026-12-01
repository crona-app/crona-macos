import AppKit
import XCTest
@testable import crona

@MainActor
final class ReviewAlignmentTests: DaemonTestCase {
    private let range = ReviewRange(start: "2001-02-01", end: "2001-02-03", previousStart: "2001-01-29", previousEnd: "2001-01-31")

    func testReviewReopensAlignmentWithoutDiscardingGenericCache() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let model = ReviewModel(connection: connection, settings: { CronaCoreSettings() })
        let range = model.range
        transport.alignmentSummaries["\(range.start):\(range.end)"] = DayAlignmentFixtures.summaryJSON(start: range.start, end: range.end, score: 50)
        model.setVisible(true)
        await waitForIssueCreator { !model.isLoading && model.alignment.currentScore == 50 }
        model.setVisible(false)
        let metricsCount = transport.methods.filter { $0 == "metrics.range" }.count
        model.setVisible(true)
        await waitForIssueCreator { model.alignment.currentScore == 50 }
        XCTAssertEqual(transport.methods.filter { $0 == "metrics.range" }.count, metricsCount)
    }

    func testReviewRevalidatesTimezoneActivationAndDeletionEvents() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let model = ReviewAlignmentModel(connection: connection, reconcileSettings: { true })
        model.setVisible(true)
        let key = "\(range.start):\(range.end)"
        transport.alignmentSummaries[key] = DayAlignmentFixtures.summaryJSON(start: range.start, end: range.end, score: 20)
        await model.refresh(range: range)
        transport.alignmentSummaries[key] = DayAlignmentFixtures.summaryJSON(start: range.start, end: range.end, score: 40)
        transport.healthTimezone = "UTC"
        _ = try await connection.refreshHealth()
        await waitForIssueCreator { model.currentScore == 40 }
        for (index, event) in ["activation", "repo.deleted", "stream.deleted"].enumerated() {
            let score = 50 + index
            transport.alignmentSummaries[key] = DayAlignmentFixtures.summaryJSON(start: range.start, end: range.end, score: score)
            if event == "activation" { NotificationCenter.default.post(name: NSApplication.didBecomeActiveNotification, object: nil) }
            else { try postDaemonEvent("{\"type\":\"\(event)\",\"payload\":{}}") }
            await waitForIssueCreator { model.currentScore == score }
        }
        model.setVisible(false)
    }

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
