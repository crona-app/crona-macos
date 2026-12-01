import XCTest
@testable import crona

@MainActor
final class ReviewAlignmentRetryTests: DaemonTestCase {
    func testPreviousOnlyRetryKeepsCurrentSummaryAndChartLoaded() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let range = ReviewRange(start: "2001-02-01", end: "2001-02-03", previousStart: "2001-01-29", previousEnd: "2001-01-31")
        let key = "2001-01-29:2001-01-31"
        transport.alignmentSummaries["2001-02-01:2001-02-03"] = DayAlignmentFixtures.summaryJSON(start: range.start, end: range.end, score: 50)
        transport.alignmentSummaries[key] = DayAlignmentFixtures.summaryJSON(start: range.previousStart, end: range.previousEnd, algorithm: "bad")
        let model = ReviewAlignmentModel(connection: connection, reconcileSettings: { true })
        model.setVisible(true)
        await model.refresh(range: range)
        let current = model.summaryState
        let chart = model.daysState
        let requestCount = transport.requests.filter { $0.params["start"]?.stringValue == range.start }.count
        transport.alignmentSummaries[key] = DayAlignmentFixtures.summaryJSON(start: range.previousStart, end: range.previousEnd, score: 25)
        transport.heldRequestKeys.insert("dashboard.day_alignment:2001-01-29")
        let retry = Task { await model.retry(.previous) }
        await waitForIssueCreator { model.previousSummaryState == .loading }
        XCTAssertEqual(model.summaryState, current)
        XCTAssertEqual(model.daysState, chart)
        XCTAssertEqual(transport.requests.filter { $0.params["start"]?.stringValue == range.start }.count, requestCount)
        transport.releaseRequests("dashboard.day_alignment:2001-01-29")
        await retry.value
        XCTAssertEqual(model.comparisonDelta, 25)
        model.setVisible(false)
    }

    func testSummaryPresentationGuardsUnknownScoresAndShowsComponentSampleCounts() throws {
        var json = DayAlignmentFixtures.summaryJSON(score: 88)
        json["status"] = "future_unknown"
        json["planAssessedDays"] = 2
        json["rhythmAssessedDays"] = 3
        let summary = try JSONDecoder().decode(CronaDayAlignmentSummary.self, from: JSONSerialization.data(withJSONObject: json))
        let display = ReviewAlignmentSummaryPresentation(summary: summary)
        XCTAssertEqual(display.scoreText, "—")
        XCTAssertTrue(display.componentCountsText.contains("Plan: 2 days"))
        XCTAssertTrue(display.componentCountsText.contains("Rhythm: 3 days"))
    }
}
