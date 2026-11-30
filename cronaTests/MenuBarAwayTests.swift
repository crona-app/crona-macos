import AppKit
import XCTest
@testable import crona

@MainActor
final class MenuBarAwayTests: XCTestCase {
    func testAwayOverridesEveryIdleTextStyleAndKeepsAnIcon() {
        var preferences = CompanionPreferences()
        for displayMode in MenuBarDisplayMode.allCases {
            preferences.menuBarDisplayMode = displayMode
            for idleMode in MenuBarIdleTextMode.allCases {
                preferences.menuBarIdleTextMode = idleMode
                XCTAssertEqual(MenuBarTextFormatter.statusItemTitle(preferences: preferences,
                    connectionState: .connected, timerSnapshot: TimerSnapshot(), isAway: true), displayMode.showsText ? "Away" : "")
                XCTAssertEqual(MenuBarIconState.away.displayMode(preferred: displayMode), displayMode == .textOnly ? .iconAndText : displayMode)
            }
            XCTAssertEqual(MenuBarIconState.idle.displayMode(preferred: displayMode), displayMode)
        }
    }

    func testAwayReplacesIdleButPreservesConnectionAndTimerStates() {
        XCTAssertEqual(MenuBarIconState.resolve(connectionState: .connected,
            timerSnapshot: TimerSnapshot(), isAway: true), .away)
        XCTAssertEqual(MenuBarIconState.resolve(connectionState: .disconnected,
            timerSnapshot: TimerSnapshot(), isAway: true), .offline)
        XCTAssertEqual(MenuBarIconState.resolve(connectionState: .error,
            timerSnapshot: TimerSnapshot(), isAway: true), .error)
        var timer = TimerSnapshot()
        timer.state = "running"
        timer.sessionID = "active"
        XCTAssertTrue(MenuBarIconState.resolve(connectionState: .connected,
            timerSnapshot: timer, isAway: true).isProgressState)
        var preferences = CompanionPreferences()
        preferences.menuBarDisplayMode = .textOnly
        XCTAssertFalse(MenuBarTextFormatter.statusItemTitle(preferences: preferences,
            connectionState: .connected, timerSnapshot: timer, isAway: true).isEmpty)
    }

    func testAwayIconIsTemplateAndAccessible() {
        let image = CronaMenuBarIconRenderer().image(for: .away)
        XCTAssertTrue(image.isTemplate)
        XCTAssertEqual(image.size, NSSize(width: 18, height: 18))
        XCTAssertEqual(MenuBarIconState.away.accessibilityDescription, "Crona - Away")
    }
}
