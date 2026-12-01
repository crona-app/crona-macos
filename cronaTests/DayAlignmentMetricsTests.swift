import XCTest
@testable import crona

@MainActor
final class DayAlignmentMetricsTests: DaemonTestCase {
    func testAlignmentFailureCannotBlankGenericActivityMetrics() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        transport.failedLibraryMethods.insert("dashboard.day_alignment_range")
        transport.libraryFixtures["metrics.range"] = [["date": connection.currentDate, "workedSeconds": 600,
            "restSeconds": 0, "sessionCount": 1, "totalIssues": 0, "completedIssues": 0, "abandonedIssues": 0,
            "totalEstimatedMinutes": 0, "habitDueCount": 0, "habitCompletedCount": 0, "habitFailedCount": 0]]
        let stats = PopoverStatsService(daemonConnection: connection, backgroundRefreshEnabled: false)
        await stats.reconcileToDate(connection.currentDate)
        XCTAssertEqual(stats.snapshot.todayMetrics?.workedSeconds, 600)
        XCTAssertTrue(stats.snapshot.isConnected)
        XCTAssertFalse(transport.methods.contains("dashboard.focus_score"))
        XCTAssertFalse(transport.methods.contains("dashboard.focus_score_range"))
    }
}
