import Foundation

@MainActor
enum CalendarActivityLoader {
    static func load(connection: DaemonConnectionService, dates: [String],
                     cached: () -> [String: PopoverStatsSnapshot]) async -> [String: PopoverStatsSnapshot] {
        guard let start = dates.min(), let end = dates.max() else { return [:] }
        do {
            let days = try await connection.withClient { try await $0.metricsRange(start: start, end: end) }
            var result = cached()
            for day in days where dates.contains(day.date) {
                var snapshot = result[day.date] ?? PopoverStatsSnapshot(date: day.date)
                snapshot.todayMetrics = day
                snapshot.isConnected = true
                snapshot.isLoading = false
                snapshot.lastErrorDescription = nil
                result[day.date] = snapshot
            }
            return result
        } catch {
            var result = cached()
            for date in dates {
                var snapshot = result[date] ?? PopoverStatsSnapshot(date: date)
                snapshot.isLoading = false
                snapshot.lastErrorDescription = error.localizedDescription
                result[date] = snapshot
            }
            return result
        }
    }
}
