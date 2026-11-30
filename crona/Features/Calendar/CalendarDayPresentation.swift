import Foundation

struct CalendarDayPresentation {
    let metric: CalendarMetric
    let snapshot: PopoverStatsSnapshot?

    var value: String {
        switch metric {
        case .focusScore: return snapshot?.focusScore.map { String($0.score) } ?? "—"
        case .workedTime:
            return snapshot?.todayMetrics.map { MenuBarTextFormatter.formatFocusDuration(seconds: $0.workedSeconds) } ?? "—"
        }
    }

    var intensity: Double? {
        switch metric {
        case .focusScore:
            return snapshot?.focusScore.map { min(1, max(0, Double($0.score) / 100)) }
        case .workedTime:
            return snapshot?.todayMetrics.map {
                min(3, max(0, Double($0.workedSeconds) / 28_800))
            }
        }
    }

    var accessibilityValue: String {
        "\(metric == .focusScore ? "Focus score" : "Worked time") \(value == "—" ? "unavailable" : value)"
    }
}
