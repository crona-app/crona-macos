import XCTest
@testable import crona

@MainActor
final class CalendarHeatmapTests: XCTestCase {
    func testWorkingTimeGradientStopsAndClamping() {
        let cases: [(Double, CalendarHeatmapColor)] = [
            (-1, .init(red: 21, green: 27, blue: 25)),
            (0, .init(red: 21, green: 27, blue: 25)),
            (0.5, .init(red: 40, green: 103, blue: 70)),
            (1, .init(red: 45, green: 124, blue: 82)),
            (2, .init(red: 117, green: 96, blue: 22)),
            (3, .init(red: 135, green: 61, blue: 67)),
            (4, .init(red: 135, green: 61, blue: 67))
        ]
        for (intensity, expected) in cases {
            XCTAssertEqual(CalendarHeatmapColor.workedTime(intensity: intensity), expected)
        }
    }

    func testOvertimeBlendsContinuouslyThroughYellowToRed() {
        XCTAssertEqual(CalendarHeatmapColor.workedTime(intensity: 1.0001),
            CalendarHeatmapColor.workedTime(intensity: 1))
        XCTAssertEqual(CalendarHeatmapColor.workedTime(intensity: 1.5), .init(red: 81, green: 110, blue: 52))
        XCTAssertEqual(CalendarHeatmapColor.workedTime(intensity: 2.5), .init(red: 126, green: 79, blue: 45))
    }

    func testWorkedTimeIntensityPreservesOvertimeUpToTwentyFourHours() {
        let day = CronaDailyMetricsDay(date: "2001-02-03", workedSeconds: 16 * 3600, restSeconds: 0,
            sessionCount: 1, totalIssues: 0, completedIssues: 0, abandonedIssues: 0,
            totalEstimatedMinutes: 0, habitDueCount: 0, habitCompletedCount: 0, habitFailedCount: 0)
        let presentation = CalendarDayPresentation(metric: .workedTime,
            snapshot: PopoverStatsSnapshot(todayMetrics: day))
        XCTAssertEqual(presentation.intensity, 2)
    }
}
