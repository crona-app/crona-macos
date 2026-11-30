import SwiftUI

struct CalendarHeatmapColor: Equatable {
    let red: Int
    let green: Int
    let blue: Int

    var color: Color {
        Color(red: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255)
    }

    /// One unit is eight hours: green at 1, yellow at 2, red at 3.
    static func workedTime(intensity: Double) -> Self {
        let value = min(3, max(0, intensity))
        let stops = [
            Self(red: 21, green: 27, blue: 25),
            Self(red: 45, green: 124, blue: 82),
            Self(red: 117, green: 96, blue: 22),
            Self(red: 135, green: 61, blue: 67)
        ]
        let index = min(2, Int(value))
        // Lift short workdays out of the near-black end without shifting hour thresholds.
        let amount = index == 0 ? pow(value, 0.35) : value - Double(index)
        let low = stops[index]
        let high = stops[index + 1]
        func blend(_ start: Int, _ end: Int) -> Int {
            Int((Double(start) + Double(end - start) * amount).rounded())
        }
        return Self(red: blend(low.red, high.red), green: blend(low.green, high.green), blue: blend(low.blue, high.blue))
    }
}
