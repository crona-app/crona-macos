import SwiftUI

struct DailyStatsSummaryView: View {
    let alignment: DayAlignmentLoadState
    let metrics: CronaDailyMetricsDay?
    let highRiskCount: Int?
    var embedded = false
    var onRetry: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DayAlignmentFactsView(state: alignment, onRetry: onRetry)
            if let metrics {
                let stats = DailyStatsPresentation(metrics: metrics)
                HStack(alignment: .top, spacing: 8) {
                    AlignmentGauge(title: "Recorded work", value: duration(metrics.workedSeconds), fraction: nil)
                    AlignmentGauge(title: "Issues", value: "\(metrics.completedIssues)/\(metrics.totalIssues)", fraction: stats.issuesFraction)
                    AlignmentGauge(title: "Habits", value: "\(metrics.habitCompletedCount)/\(metrics.habitDueCount)", fraction: stats.habitsFraction)
                }
                Divider().overlay(PopupVisualTheme.divider.opacity(0.5))
                HStack {
                    fact("Sessions", value: String(metrics.sessionCount))
                    fact("Average", value: stats.averageSessionSeconds.map(duration) ?? "—")
                    fact("Breaks", value: duration(metrics.restSeconds))
                }
                if let highRiskCount, highRiskCount > 0 {
                    Text("\(highRiskCount) high-risk issues").font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .padding(embedded ? 0 : 14)
        .background {
            if !embedded { subtleCardBackground(stroke: PopupVisualTheme.border, cornerRadius: 20) }
        }
    }

    private func fact(_ title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.caption.weight(.semibold)).monospacedDigit()
        }.frame(maxWidth: .infinity)
    }
    private func duration(_ seconds: Int) -> String { MenuBarTextFormatter.formatCompactDuration(seconds: max(0, seconds)) }
}
