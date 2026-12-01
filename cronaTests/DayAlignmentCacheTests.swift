import XCTest
@testable import crona

@MainActor
final class DayAlignmentCacheTests: XCTestCase {
    func testCacheRetainsThreeMonthsAndProtectedDates() throws {
        var cache = DayAlignmentCache()
        cache.protectedDates = ["2001-01-01"]
        for date in ["2001-01-01", "2001-02-01", "2001-03-01", "2001-04-01", "2001-05-01"] {
            cache[date] = .loaded(try DayAlignmentFixtures.day(date: date))
        }
        XCTAssertNotNil(cache["2001-01-01"]?.day)
        XCTAssertNil(cache["2001-02-01"])
        XCTAssertNotNil(cache["2001-05-01"]?.day)
    }
}
