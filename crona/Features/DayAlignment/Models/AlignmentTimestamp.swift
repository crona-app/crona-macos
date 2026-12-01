import Foundation

/// Strict RFC3339 token validation; Foundation's ISO parser accepts trailing junk and normalizes invalid dates.
@MainActor
enum AlignmentTimestamp {
    static func date(_ text: String) -> Date? {
        let pattern = #"\A([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2}):([0-9]{2})(?:\.([0-9]{1,9}))?(Z|[+-][0-9]{2}:[0-9]{2})\z"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        func component(_ index: Int) -> String {
            guard let range = Range(match.range(at: index), in: text) else { return "" }
            return String(text[range])
        }
        guard let year = Int(component(1)), year > 0, let month = Int(component(2)), (1...12).contains(month),
              let day = Int(component(3)), (1...31).contains(day),
              let hour = Int(component(4)), (0...23).contains(hour),
              let minute = Int(component(5)), (0...59).contains(minute),
              let second = Int(component(6)), (0...59).contains(second) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let parts = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
        guard let date = calendar.date(from: parts),
              calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date) == parts else { return nil }
        let zone = component(8)
        var offset = 0
        if zone != "Z" {
            let hours = Int(zone.dropFirst().prefix(2))!
            let minutes = Int(zone.suffix(2))!
            guard hours <= 23, minutes <= 59 else { return nil }
            offset = (hours * 3600 + minutes * 60) * (zone.first == "-" ? -1 : 1)
        }
        let fraction = Double("0." + component(7)) ?? 0
        return date.addingTimeInterval(fraction - Double(offset))
    }
}
