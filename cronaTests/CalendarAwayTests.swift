import XCTest
@testable import crona

@MainActor
final class CalendarAwayTests: XCTestCase {
    func testAwaySuppressesCachedScoresAndWorkedTime() {
        let metrics = CronaDailyMetricsDay(date: "2001-02-03", workedSeconds: 5_400, restSeconds: 0,
            sessionCount: 1, totalIssues: 1, completedIssues: 1, abandonedIssues: 0,
            totalEstimatedMinutes: 90, habitDueCount: 0, habitCompletedCount: 0, habitFailedCount: 0)
        let snapshot = PopoverStatsSnapshot(date: metrics.date, todayMetrics: metrics)
        for metric in CalendarMetric.allCases {
            let presentation = CalendarDayPresentation(metric: metric, snapshot: snapshot, isAway: true)
            XCTAssertEqual(presentation.value, "Away")
            XCTAssertEqual(presentation.accessibilityValue, "Away")
            XCTAssertNil(presentation.intensity)
        }
        XCTAssertEqual(CalendarDayPresentation(metric: .workedTime, snapshot: snapshot).value, "1h30m")
    }

    func testAwayClassificationRespectsRecordedHistoryAndCurrentRules() {
        let settings = CronaCoreSettings(awayModeEnabled: true, awayDates: ["2026-11-28"],
            restSpecificDates: ["2026-11-27", "2026-12-01"])
        XCTAssertTrue(CalendarDayPresentation.isAway(date: "2026-11-28", today: "2026-11-30", settings: settings))
        XCTAssertFalse(CalendarDayPresentation.isAway(date: "2026-11-27", today: "2026-11-30", settings: settings))
        XCTAssertTrue(CalendarDayPresentation.isAway(date: "2026-11-30", today: "2026-11-30", settings: settings))
        XCTAssertTrue(CalendarDayPresentation.isAway(date: "2026-12-01", today: "2026-11-30", settings: settings))
        XCTAssertFalse(CalendarDayPresentation.isAway(date: "2026-12-02", today: "2026-11-30", settings: settings))
    }
}
