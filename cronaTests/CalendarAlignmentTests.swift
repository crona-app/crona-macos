import XCTest
@testable import crona

@MainActor
final class CalendarAlignmentTests: XCTestCase {
    func testCalendarUsesAssessedAlignmentZeroButNotPartialOrFuture() throws {
        let zero = try DayAlignmentFixtures.day(score: 0, plan: 0, rhythm: 0)
        let scored = CalendarDayPresentation(metric: .dayAlignment, snapshot: nil, alignment: .loaded(zero))
        XCTAssertEqual(scored.value, "0")
        XCTAssertEqual(scored.intensity, 0)
        let partial = try DayAlignmentFixtures.day(score: nil, rhythm: nil, status: "partial")
        let missing = CalendarDayPresentation(metric: .dayAlignment, snapshot: nil, alignment: .loaded(partial))
        XCTAssertNil(missing.intensity)
        XCTAssertEqual(missing.value, "—")
        let away = CalendarDayPresentation(metric: .dayAlignment, snapshot: nil,
            alignment: .loaded(try DayAlignmentFixtures.day(status: "away")))
        XCTAssertEqual(away.value, "Away")
        XCTAssertNil(away.intensity)
        let future = CalendarDayPresentation(metric: .dayAlignment, snapshot: nil,
            alignment: .loaded(try DayAlignmentFixtures.day(status: "future")))
        XCTAssertEqual(future.value, "")
    }

    func testMetricRetainsSharedStorageKey() throws {
        XCTAssertEqual(CalendarMetric.dayAlignment.rawValue, "focus_score")
        XCTAssertEqual(CalendarMetric.dayAlignment.title, "Day Alignment")
    }
}
