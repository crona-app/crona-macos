import XCTest
@testable import crona

@MainActor
final class ReviewAlignmentSeriesTests: XCTestCase {
    func testMissingAndAwayDaysBreakLinesButMeasuredZeroRemains() throws {
        let days = [try DayAlignmentFixtures.day(date: "2001-02-01", score: 0),
                    try DayAlignmentFixtures.day(date: "2001-02-02", score: nil, status: "away"),
                    try DayAlignmentFixtures.day(date: "2001-02-03", score: 88),
                    try DayAlignmentFixtures.day(date: "2001-02-05", score: 100)]
        let points = ReviewAlignmentSeries.points(dates: ["2001-02-01", "2001-02-02", "2001-02-03", "2001-02-04", "2001-02-05"], days: days)
        XCTAssertEqual(points.map(\.score), [0, 88, 100])
        XCTAssertEqual(Set(points.map(\.run)).count, 3)
    }
}
