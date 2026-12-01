import XCTest
@testable import crona

@MainActor
final class CalendarDisplayTests: DaemonTestCase {
    func testCalendarSettingsDecodeSharedWireValuesAndDefaults() throws {
        let defaults = try JSONDecoder().decode(CronaCoreSettings.self, from: Data("{}".utf8))
        XCTAssertFalse(defaults.calendarHeatmap)
        XCTAssertEqual(defaults.calendarMetric, .dayAlignment)
        let shared = try JSONDecoder().decode(CronaCoreSettings.self,
            from: Data(#"{"calendarHeatmap":true,"calendarMetric":"working_time"}"#.utf8))
        XCTAssertTrue(shared.calendarHeatmap)
        XCTAssertEqual(shared.calendarMetric, .workedTime)
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(shared)) as! [String: Any]
        XCTAssertEqual(encoded["calendarMetric"] as? String, "working_time")
        let unknown = try JSONDecoder().decode(CronaCoreSettings.self,
            from: Data(#"{"calendarMetric":"future_metric"}"#.utf8))
        XCTAssertEqual(unknown.calendarMetric, .dayAlignment)
    }

    func testSharedCalendarPatchesAndExternalChangesRefreshTheMac() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let settings = CoreSettingsService(daemonConnection: connection)
        await settings.patch(key: "calendarHeatmap", value: .bool(true))
        await settings.patch(key: "calendarMetric", value: .string("working_time"))
        XCTAssertTrue(settings.settings.calendarHeatmap)
        XCTAssertEqual(settings.settings.calendarMetric, .workedTime)
        transport.calendarHeatmapFixture = false
        transport.calendarMetricFixture = "focus_score"
        try postDaemonEvent(#"{"type":"settings.changed","payload":{}}"#)
        await waitForIssueCreator { !settings.settings.calendarHeatmap && settings.settings.calendarMetric == .dayAlignment }
    }

    func testWorkedTimeUsesWorkWithoutBreaksAndTheSharedEightHourScale() throws {
        let snapshot = PopoverStatsSnapshot(date: "2001-02-03", todayMetrics: try metric(seconds: 5_400))
        let display = CalendarDayPresentation(metric: .workedTime, snapshot: snapshot)
        XCTAssertEqual(display.value, "1h30m")
        XCTAssertEqual(display.intensity, 0.1875)
        XCTAssertEqual(display.accessibilityValue, "Worked time 1h30m")
        let zero = CalendarDayPresentation(metric: .workedTime,
            snapshot: PopoverStatsSnapshot(todayMetrics: try metric(seconds: 0)))
        XCTAssertEqual(zero.value, "0m")
        XCTAssertEqual(zero.intensity, 0)
        let missing = CalendarDayPresentation(metric: .workedTime, snapshot: nil)
        XCTAssertNil(missing.intensity)
        XCTAssertEqual(missing.value, "—")
    }

    func testCalendarPrefetchLoadsMetricsEvenWhenScoresFail() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        transport.libraryFixtures["metrics.range"] = [try JSONSerialization.jsonObject(with: JSONEncoder().encode(metric(seconds: 5_400)))]
        transport.failedLibraryMethods.insert("dashboard.focus_score_range")
        let stats = PopoverStatsService(daemonConnection: connection, backgroundRefreshEnabled: false)
        await stats.prefetchCalendarDates(["2001-02-03"])
        XCTAssertEqual(stats.cachedSnapshot(for: "2001-02-03")?.todayMetrics?.workedSeconds, 5_400)
        XCTAssertTrue(transport.methods.contains("metrics.range"))
    }

    private func metric(seconds: Int) throws -> CronaDailyMetricsDay {
        let json = """
        {"date":"2001-02-03","workedSeconds":\(seconds),"restSeconds":1800,"sessionCount":2,
        "totalIssues":1,"completedIssues":0,"abandonedIssues":0,"totalEstimatedMinutes":90,
        "habitDueCount":0,"habitCompletedCount":0,"habitFailedCount":0}
        """
        return try JSONDecoder().decode(CronaDailyMetricsDay.self, from: Data(json.utf8))
    }
}
