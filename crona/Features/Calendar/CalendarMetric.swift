import Foundation

enum CalendarMetric: String, Codable, CaseIterable, Identifiable {
    case dayAlignment = "focus_score"
    case workedTime = "working_time"
    var id: Self { self }
    var title: String { self == .dayAlignment ? "Day Alignment" : "Worked Time" }
}
