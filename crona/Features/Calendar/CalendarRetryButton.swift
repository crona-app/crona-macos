import SwiftUI

struct CalendarRetryButton: View {
    @ObservedObject var alignment: DayAlignmentModel
    @ObservedObject var stats: PopoverStatsService
    let dates: [String]

    private var failedAlignment: Bool {
        dates.contains { if case .failed = alignment.state(for: $0) { return true }; return false }
    }
    private var failedMetrics: Bool {
        dates.contains { stats.cachedSnapshot(for: $0)?.lastErrorDescription != nil }
    }

    var body: some View {
        if failedAlignment || failedMetrics {
            Button {
                let retryAlignment = failedAlignment
                let retryMetrics = failedMetrics
                Task {
                    async let days: Void = retryAlignment ? alignment.prefetch(dates: dates) : ()
                    async let metrics: Void = retryMetrics ? stats.prefetchCalendarDates(dates) : ()
                    _ = await (days, metrics)
                }
            } label: { Image(systemName: "arrow.clockwise") }
            .buttonStyle(.plain)
            .help("Retry unavailable calendar data")
            .accessibilityLabel("Retry unavailable calendar data")
        }
    }
}
