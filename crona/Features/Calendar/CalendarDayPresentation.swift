import Foundation

struct CalendarDayPresentation {
    let metric: CalendarMetric
    let snapshot: PopoverStatsSnapshot?
    let isAway: Bool
    let isFuture: Bool
    let alignment: DayAlignmentLoadState

    init(metric: CalendarMetric, snapshot: PopoverStatsSnapshot?, alignment: DayAlignmentLoadState = .idle,
         isAway: Bool = false, isFuture: Bool = false) {
        self.metric = metric
        self.snapshot = snapshot
        self.isAway = isAway || alignment.day?.status == .away
        self.isFuture = isFuture || alignment.day?.status == .future
        self.alignment = alignment
    }

    static func isAway(date: String, today: String, settings: CronaCoreSettings) -> Bool {
        if settings.isHistoricalAwayDate(date) { return true }
        guard date >= today else { return false }
        return settings.isConfiguredRestDate(date) || (date == today && settings.awayModeEnabled)
    }

    var value: String {
        if isAway { return "Away" }
        if isFuture { return "" }
        switch metric {
        case .dayAlignment: return DayAlignmentPresentation(state: alignment).scoreText
        case .workedTime:
            return snapshot?.todayMetrics.map { MenuBarTextFormatter.formatFocusDuration(seconds: $0.workedSeconds) } ?? "—"
        }
    }

    var intensity: Double? {
        guard !isAway, !isFuture else { return nil }
        switch metric {
        case .dayAlignment:
            return DayAlignmentPresentation(state: alignment).scoreFraction
        case .workedTime:
            return snapshot?.todayMetrics.map {
                min(3, max(0, Double($0.workedSeconds) / 28_800))
            }
        }
    }

    var accessibilityValue: String {
        if isAway { return "Away" }
        if isFuture { return "Future day" }
        if metric == .dayAlignment, case .failed(let error) = alignment { return "Day Alignment unavailable: \(error)" }
        if metric == .workedTime, let error = snapshot?.lastErrorDescription { return "Worked time unavailable: \(error)" }
        return "\(metric == .dayAlignment ? "Day Alignment" : "Worked time") \(value == "—" ? "unavailable" : value)"
    }
}
