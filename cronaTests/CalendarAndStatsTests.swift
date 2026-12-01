import XCTest
@testable import crona

@MainActor
final class CalendarAndStatsTests: DaemonTestCase {
    func testCoreSettingsDecodeAndClassifyAwayDates() throws {
        let settings = try JSONDecoder().decode(
            CronaCoreSettings.self,
            from: """
            {
              "awayModeEnabled":false,
              "awayDates":["2026-08-10"],
              "restWeekdays":[0],
              "restSpecificDates":["2026-08-12"]
            }
            """.data(using: .utf8)!
        )

        XCTAssertTrue(settings.isHistoricalAwayDate("2026-08-10"))
        XCTAssertTrue(settings.isConfiguredRestDate("2026-08-12"))
        XCTAssertTrue(settings.isConfiguredRestDate("2026-08-16"))
        XCTAssertFalse(settings.isConfiguredRestDate("2026-08-10"))
    }

    func testCoreSettingsDecodeDateDisplaySettingsAndFormatPresets() throws {
        let settings = try JSONDecoder().decode(
            CronaCoreSettings.self,
            from: """
            {
              "awayModeEnabled": false,
              "dateDisplayPreset": "us",
              "dateDisplayFormat": ""
            }
            """.data(using: .utf8)!
        )

        XCTAssertEqual(settings.dateDisplayPreset, "us")
        XCTAssertEqual(
            CronaDateDisplayFormatter.string(fromISODate: "2026-08-16", settings: settings),
            "08/16/2026"
        )
    }

    func testCronaDateDisplayFormatterSupportsCustomMomentPatternsAndLiterals() {
        let settings = CronaCoreSettings(
            dateDisplayPreset: "custom",
            dateDisplayFormat: "Do MMM YYYY [focus]"
        )

        XCTAssertEqual(
            CronaDateDisplayFormatter.string(fromISODate: "2026-08-01", settings: settings),
            "1st Aug 2026 focus"
        )
    }

    func testCalendarDayAccessibilityDescribesStateWithoutColor() {
        let label = CalendarDayAccessibility.label(
            date: "2026-08-09",
            isAway: true,
            isToday: true,
            isSelected: true,
            locale: Locale(identifier: "en_US")
        )

        XCTAssertTrue(label.contains("Aug"))
        XCTAssertTrue(label.contains("away day"))
        XCTAssertTrue(label.contains("today"))
        XCTAssertTrue(label.contains("selected"))
    }

    func testCalendarMonthRangeIsBoundedByDisplayedMonthAndToday() {
        let pastMonth = PopoverStatsService.monthRange(
            for: "2026-07-15",
            through: "2026-08-18"
        )
        XCTAssertEqual(pastMonth.first, "2026-07-01")
        XCTAssertEqual(pastMonth.last, "2026-07-31")
        XCTAssertEqual(pastMonth.count, 31)

        let currentMonth = PopoverStatsService.monthRange(
            for: "2026-08-01",
            through: "2026-08-18"
        )
        XCTAssertEqual(currentMonth.first, "2026-08-01")
        XCTAssertEqual(currentMonth.last, "2026-08-18")
        XCTAssertEqual(currentMonth.count, 18)
    }

    func testCronaCalendarDateFormatsWireDateForLocale() {
        let formatted = CronaCalendarDate.localizedString(
            from: "2026-08-09",
            locale: Locale(identifier: "en_US")
        )

        XCTAssertNotNil(formatted)
        XCTAssertTrue(formatted?.contains("2026") == true)
        XCTAssertNil(CronaCalendarDate.localizedString(from: "not-a-date"))
    }

    func testCronaCalendarDateQuickChoicesAreStable() throws {
        XCTAssertEqual(
            CronaCalendarDate.adding(days: 1, to: "2026-07-26"),
            "2026-07-27"
        )
        XCTAssertEqual(
            CronaCalendarDate.adding(days: 7, to: "2026-07-26"),
            "2026-08-02"
        )
        let date = try XCTUnwrap(CronaCalendarDate.date(from: "2026-08-02"))
        XCTAssertEqual(CronaCalendarDate.string(from: date), "2026-08-02")
    }
}
