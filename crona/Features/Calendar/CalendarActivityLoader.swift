import Foundation

@MainActor
enum CalendarActivityLoader {
    static func load(connection: DaemonConnectionService, dates: [String],
                     cached: () -> [String: PopoverStatsSnapshot]) async -> [String: PopoverStatsSnapshot] {
        guard let start = dates.min(), let end = dates.max() else { return [:] }
        async let scores = capture { try await connection.withClient { try await $0.dashboardFocusScoreRange(start: start, end: end) } }
        async let metrics = capture { try await connection.withClient { try await $0.metricsRange(start: start, end: end) } }
        let (scoreResult, metricsResult) = await (scores, metrics)
        var result = cached()
        if case .success(let days) = scoreResult {
            for day in days where dates.contains(day.date) {
                var snapshot = result[day.date] ?? PopoverStatsSnapshot(date: day.date)
                snapshot.focusScore = day.hasData ? CronaFocusScoreSummary(
                    startDate: day.date, endDate: day.date, score: day.score, level: day.level,
                    reason: day.reason, workedSeconds: snapshot.todayMetrics?.workedSeconds ?? 0,
                    restSeconds: 0, sessionCount: 0, focusDays: 0, days: 1, targetWorkedSeconds: 0) : nil
                snapshot.scoreMessage = day.hasData ? PopoverStatsService.message(for: day.reason) : ""
                snapshot.isConnected = true
                snapshot.isLoading = false
                snapshot.lastErrorDescription = nil
                result[day.date] = snapshot
            }
        }
        if case .success(let days) = metricsResult {
            for day in days where dates.contains(day.date) {
                var snapshot = result[day.date] ?? PopoverStatsSnapshot(date: day.date)
                snapshot.todayMetrics = day
                snapshot.isConnected = true
                snapshot.isLoading = false
                snapshot.lastErrorDescription = nil
                result[day.date] = snapshot
            }
        }
        return result
    }

    private static func capture<T>(_ operation: () async throws -> T) async -> Result<T, Error> {
        do { return .success(try await operation()) }
        catch { return .failure(error) }
    }
}
