import XCTest
@testable import crona

@MainActor
final class DayAlignmentPresentationTests: XCTestCase {
    func testAssessedZeroAndMissingComponentsStayDistinct() throws {
        let zero = DayAlignmentPresentation(state: .loaded(try DayAlignmentFixtures.day(score: 0, plan: 0, rhythm: 0)))
        XCTAssertEqual(zero.scoreText, "0")
        XCTAssertEqual(zero.scoreFraction, 0)
        XCTAssertEqual(zero.level, .low)
        let partial = DayAlignmentPresentation(state: .loaded(try DayAlignmentFixtures.day(score: nil, rhythm: nil,
            status: "partial", reasons: ["missing_boundaries"])))
        XCTAssertEqual(partial.scoreText, "—")
        XCTAssertNil(partial.scoreFraction)
        XCTAssertEqual(partial.planText, "75%")
        XCTAssertEqual(partial.rhythmText, "—")
        XCTAssertTrue(partial.message.contains("Start and End"))
    }

    func testOverlapIsInformationalAndLiveCopyIsConcise() throws {
        let presentation = DayAlignmentPresentation(state: .loaded(try DayAlignmentFixtures.day(
            reasons: ["overlap_counted_once", "future_informational_reason"], provisional: true)))
        XCTAssertEqual(presentation.scoreText, "88")
        XCTAssertEqual(presentation.planText, "75%")
        XCTAssertEqual(presentation.rhythmText, "100%")
        XCTAssertTrue(presentation.message.contains("Today so far · finished sessions only"))
        XCTAssertTrue(presentation.message.contains("Overlapping time counted once"))
        XCTAssertFalse(presentation.message.contains("assessed day"))
    }

    func testUnknownAwayFutureAndIncompleteNeverShowScoredProgress() throws {
        for status in ["new_status", "away", "future", "not_assessed"] {
            let presentation = DayAlignmentPresentation(state: .loaded(try DayAlignmentFixtures.day(status: status)))
            XCTAssertNil(presentation.scoreFraction)
            XCTAssertNil(presentation.planFraction)
        }
        let incomplete = DayAlignmentPresentation(state: .loaded(try DayAlignmentFixtures.day(
            score: nil, rhythm: nil, status: "partial", reasons: ["unlocated_work"], complete: false)))
        XCTAssertNil(incomplete.planFraction)
        XCTAssertTrue(incomplete.message.contains("incomplete"))
    }
}
