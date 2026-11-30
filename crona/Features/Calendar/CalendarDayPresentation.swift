import Foundation

struct CalendarDayPresentation {
    let metric: CalendarMetric
    let snapshot: PopoverStatsSnapshot?
    let isAway: Bool

    init(metric: CalendarMetric, snapshot: PopoverStatsSnapshot?, isAway: Bool = false) {
        self.metric = metric
        self.snapshot = snapshot
        self.isAway = isAway
    }

    static func isAway(date: String, today: String, settings: CronaCoreSettings) -> Bool {
        if settings.isHistoricalAwayDate(date) { return true }
        guard date >= today else { return false }
        return settings.isConfiguredRestDate(date) || (date == today && settings.awayModeEnabled)
    }

    var value: String {
        if isAway { return "Away" }
        switch metric {
        case .focusScore: return snapshot?.focusScore.map { String($0.score) } ?? "—"
        case .workedTime:
            return snapshot?.todayMetrics.map { MenuBarTextFormatter.formatFocusDuration(seconds: $0.workedSeconds) } ?? "—"
        }
    }

    var intensity: Double? {
        guard !isAway else { return nil }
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
        if isAway { return "Away" }
        return "\(metric == .focusScore ? "Focus score" : "Worked time") \(value == "—" ? "unavailable" : value)"
    }
}
