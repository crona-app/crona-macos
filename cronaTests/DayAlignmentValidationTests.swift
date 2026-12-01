import XCTest
@testable import crona

@MainActor
final class DayAlignmentValidationTests: XCTestCase {
    func testMalformedOrEmptyReportBoundsCannotBecomeScoredData() throws {
        for value in ["2026-12-01T12:00:00Zjunk", "2026-02-30T12:00:00Z", ""] {
            var json = DayAlignmentFixtures.dayJSON()
            json["reportStart"] = value
            let row = try JSONDecoder().decode(CronaDayAlignmentDay.self, from: JSONSerialization.data(withJSONObject: json))
            XCTAssertThrowsError(try DayAlignmentValidation.rows([row], dates: [row.date]), value)
        }
    }

    func testNanosecondsOffsetsAndMissingWorkWindowsRemainValid() throws {
        var json = DayAlignmentFixtures.dayJSON(score: nil, rhythm: nil, status: "partial", reasons: ["missing_boundaries"])
        json["reportStart"] = "2001-02-03T09:00:00.123456789+05:30"
        json["reportEnd"] = "2001-02-04T09:00:00.123456789+05:30"
        json["windowStart"] = ""
        json["windowEnd"] = ""
        let row = try JSONDecoder().decode(CronaDayAlignmentDay.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNoThrow(try DayAlignmentValidation.rows([row], dates: [row.date]))
    }
}
