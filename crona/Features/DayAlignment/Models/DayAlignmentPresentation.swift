import Foundation

struct DayAlignmentPresentation {
    enum Level { case low, steady, strong, unavailable }
    let state: DayAlignmentLoadState
    var day: CronaDayAlignmentDay? { state.day }
    private var hasComponents: Bool {
        guard let day else { return false }
        return day.workDataComplete && (day.status == .assessed || day.status == .partial)
    }
    var score: Int? {
        guard let day, hasComponents, day.status == .assessed else { return nil }
        return day.score
    }
    var scoreText: String {
        if let score { return String(score) }
        if day?.status == .away { return "Away" }
        if day?.status == .future { return "" }
        switch state { case .idle, .loading: return "…"; default: return "—" }
    }
    var scoreFraction: Double? { score.map { Double($0) / 100 } }
    var planFraction: Double? { hasComponents ? day?.planPercent.map { $0 / 100 } : nil }
    var rhythmFraction: Double? { hasComponents ? day?.rhythmPercent.map { $0 / 100 } : nil }
    var planText: String { planFraction.map { String(format: "%.0f%%", $0 * 100) } ?? "—" }
    var rhythmText: String { rhythmFraction.map { String(format: "%.0f%%", $0 * 100) } ?? "—" }
    var level: Level {
        guard let score else { return .unavailable }
        return score >= 75 ? .strong : (score >= 45 ? .steady : .low)
    }
    var message: String {
        if case .failed(let error) = state { return "Day Alignment unavailable: \(error)" }
        guard let day else { return "Loading Day Alignment…" }
        if day.status == .away { return "Away · excluded from alignment" }
        if day.status == .future { return "" }
        var messages: [String] = []
        if day.provisional { messages.append("Today so far · finished sessions only") }
        if !day.workDataComplete { messages.append("Recorded work data is incomplete") }
        for reason in day.reasons {
            switch reason {
            case "no_work": messages.append("No recorded work")
            case "no_plan": messages.append("No recorded plan")
            case "missing_boundaries": messages.append("Configure Start and End of Day boundaries")
            case "unlocated_work": messages.append("Work timing is incomplete")
            case "overlap_counted_once": messages.append("Overlapping time counted once")
            default: break
            }
        }
        if ![.assessed, .partial, .notAssessed].contains(day.status) { messages.append("Alignment status unavailable") }
        if messages.isEmpty && day.status == .notAssessed { messages.append("Not assessed") }
        return messages.joined(separator: " · ")
    }
    static let historyHelp = "Day Alignment measures recorded work on the daily plan and inside the configured work window. Historical alignment uses current boundary settings and daemon timezone, so changing them can change past results."
}
