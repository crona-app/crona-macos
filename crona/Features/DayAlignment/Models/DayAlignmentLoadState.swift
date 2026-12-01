import Foundation

enum DayAlignmentLoadState: Equatable {
    case idle
    case loading
    case loaded(CronaDayAlignmentDay)
    case failed(String)

    var day: CronaDayAlignmentDay? {
        if case .loaded(let day) = self { return day }
        return nil
    }
}
