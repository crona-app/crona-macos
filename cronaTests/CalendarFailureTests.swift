import XCTest
@testable import crona

@MainActor
final class CalendarFailureTests: DaemonTestCase {
    func testAlignmentFailureRetainsActionableDetails() {
        let display = CalendarDayPresentation(metric: .dayAlignment, snapshot: nil,
            alignment: .failed("Connection timed out"))
        XCTAssertTrue(display.accessibilityValue.contains("Connection timed out"))
        XCTAssertNil(display.intensity)
    }

    func testColdMetricsFailureFinishesLoadingAndCanBeRetried() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        transport.failedLibraryMethods.insert("metrics.range")
        let stats = PopoverStatsService(daemonConnection: connection, backgroundRefreshEnabled: false)
        await stats.prefetchCalendarDates(["2001-02-01"])
        let failed = try XCTUnwrap(stats.cachedSnapshot(for: "2001-02-01"))
        XCTAssertFalse(failed.isLoading)
        XCTAssertNotNil(failed.lastErrorDescription)
        transport.failedLibraryMethods.remove("metrics.range")
        transport.libraryFixtures["metrics.range"] = [["date":"2001-02-01","workedSeconds":60,"restSeconds":0,
            "sessionCount":1,"totalIssues":0,"completedIssues":0,"abandonedIssues":0,"totalEstimatedMinutes":0,
            "habitDueCount":0,"habitCompletedCount":0,"habitFailedCount":0]]
        await stats.prefetchCalendarDates(["2001-02-01"])
        XCTAssertEqual(stats.cachedSnapshot(for: "2001-02-01")?.todayMetrics?.workedSeconds, 60)
        XCTAssertNil(stats.cachedSnapshot(for: "2001-02-01")?.lastErrorDescription)
    }
}
