import Foundation

enum CalendarMetric: String, Codable, CaseIterable, Identifiable {
    case focusScore = "focus_score"
    case workedTime = "working_time"
    var id: Self { self }
    var title: String { self == .focusScore ? "Focus Score" : "Worked Time" }
}
