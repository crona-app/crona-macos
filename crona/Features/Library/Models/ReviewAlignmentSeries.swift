import Foundation

@MainActor
enum ReviewAlignmentSeries {
    struct Point: Identifiable, Equatable {
        var id: String { date }
        let date: String
        let score: Int
        let run: Int
    }

    static func points(dates: [String], days: [CronaDayAlignmentDay]) -> [Point] {
        var byDate: [String: CronaDayAlignmentDay] = [:]
        for day in days { byDate[day.date] = day }
        var run = 0
        var points: [Point] = []
        for date in dates {
            guard let day = byDate[date], let score = DayAlignmentPresentation(state: .loaded(day)).score else {
                run += 1
                continue
            }
            points.append(Point(date: date, score: score, run: run))
        }
        return points
    }
}
