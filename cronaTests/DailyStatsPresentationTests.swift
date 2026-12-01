import XCTest
@testable import crona

@MainActor
final class DailyStatsPresentationTests: XCTestCase {
    func testActivityFactsDoNotDependOnAnAlignmentScoreOrBreakRatio() {
        let metrics = CronaDailyMetricsDay(date: "2001-02-03", workedSeconds: 3600, restSeconds: 1200,
            sessionCount: 2, totalIssues: 4, completedIssues: 1, abandonedIssues: 0,
            totalEstimatedMinutes: 30, habitDueCount: 2, habitCompletedCount: 1, habitFailedCount: 0)
        let stats = DailyStatsPresentation(metrics: metrics)
        XCTAssertEqual(stats.averageSessionSeconds, 1800)
        XCTAssertEqual(stats.issuesFraction, 0.25)
        XCTAssertEqual(stats.habitsFraction, 0.5)
    }

    func testEmptyActivityDoesNotInventAnAverage() {
        let metrics = CronaDailyMetricsDay(date: "2001-02-03", workedSeconds: 0, restSeconds: 0,
            sessionCount: 0, totalIssues: 0, completedIssues: 0, abandonedIssues: 0,
            totalEstimatedMinutes: 0, habitDueCount: 0, habitCompletedCount: 0, habitFailedCount: 0)
        let stats = DailyStatsPresentation(metrics: metrics)
        XCTAssertNil(stats.averageSessionSeconds)
        XCTAssertEqual(stats.issuesFraction, 0)
        XCTAssertEqual(stats.habitsFraction, 0)
    }
}
