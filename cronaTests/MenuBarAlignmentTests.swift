import XCTest
@testable import crona

@MainActor
final class MenuBarAlignmentTests: XCTestCase {
    func testSavedScoreChoiceUsesNewAlignmentWithoutChangingRawValue() throws {
        let mode = try JSONDecoder().decode(MenuBarIdleTextMode.self, from: Data(#""focusScore""#.utf8))
        XCTAssertEqual(mode, .dayAlignment)
        XCTAssertEqual(mode.title, "Day Alignment")
        var preferences = CompanionPreferences()
        preferences.menuBarDisplayMode = .textOnly
        preferences.menuBarIdleTextMode = mode
        let zero = try DayAlignmentFixtures.day(score: 0)
        XCTAssertEqual(title(preferences, state: .loaded(zero)), "0")
        let empty = try DayAlignmentFixtures.day(score: nil, plan: nil, rhythm: nil, status: "not_assessed")
        XCTAssertEqual(title(preferences, state: .loaded(empty)), "—")
        XCTAssertEqual(title(preferences, state: .loading), "…")
        XCTAssertEqual(title(preferences, state: .failed("Offline")), "—")
        XCTAssertEqual(MenuBarTextFormatter.statusItemTitle(preferences: preferences, connectionState: .connected,
            timerSnapshot: TimerSnapshot(), todayAlignment: .loaded(zero), isAway: true), "Away")
    }

    private func title(_ preferences: CompanionPreferences, state: DayAlignmentLoadState) -> String {
        MenuBarTextFormatter.statusItemTitle(preferences: preferences, connectionState: .connected,
            timerSnapshot: TimerSnapshot(), todayAlignment: state)
    }
}
