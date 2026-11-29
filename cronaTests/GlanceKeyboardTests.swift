import AppKit
import XCTest
@testable import crona

@MainActor
final class GlanceKeyboardTests: DaemonTestCase {
    func testIssueShortcutAcceptsLowercaseAndShiftUppercase() async throws {
        let (connection, _) = try await issueCreatorConnection()
        defer { connection.stop() }
        let state = CompanionAppState(daemonConnection: connection, preferences: isolatedPreferences())
        XCTAssertTrue(handle("i", state: state))
        XCTAssertTrue(state.issueCreator.isPresented)
        let uppercaseState = CompanionAppState(daemonConnection: connection, preferences: isolatedPreferences())
        XCTAssertTrue(handle("I", modifiers: .shift, state: uppercaseState))
        XCTAssertTrue(uppercaseState.issueCreator.isPresented)
    }

    func testBulkAddAndSessionShortcutsOpenTheirFlows() async throws {
        let (connection, _) = try await issueCreatorConnection()
        defer { connection.stop() }
        let state = CompanionAppState(daemonConnection: connection, preferences: isolatedPreferences())
        XCTAssertTrue(handle("b", state: state))
        XCTAssertTrue(state.glance.showsCapture)
        state.glance.handleEscape()
        XCTAssertTrue(handle("s", state: state))
        XCTAssertTrue(state.glance.showsSetup)
    }

    func testTypingModifiersAndRepeatsDoNotOpenCreator() async throws {
        let (connection, _) = try await issueCreatorConnection()
        defer { connection.stop() }
        let state = CompanionAppState(daemonConnection: connection, preferences: isolatedPreferences())
        XCTAssertFalse(handle("i", state: state, isEditing: true))
        for modifier: NSEvent.ModifierFlags in [.command, .control, .option] {
            XCTAssertFalse(handle("i", modifiers: modifier, state: state))
        }
        XCTAssertFalse(handle("i", state: state, isRepeat: true))
        XCTAssertFalse(state.issueCreator.isPresented)
    }

    func testOpenCardsAndCustomizationBlockShortcuts() async throws {
        let (connection, _) = try await issueCreatorConnection()
        defer { connection.stop() }
        let state = CompanionAppState(daemonConnection: connection, preferences: isolatedPreferences())
        state.glance.showsCustomization = true
        XCTAssertFalse(handle("i", state: state))
        state.glance.showsCustomization = false
        state.glance.toggleCapture()
        XCTAssertFalse(handle("i", state: state))
        state.glance.showsCapture = false
        state.issueCreator.presentCreator()
        XCTAssertFalse(handle("b", state: state))
        XCTAssertFalse(state.glance.showsCapture)
    }

    func testArrowNavigationAndHistoricalDayActionRestrictions() async throws {
        let (connection, _) = try await issueCreatorConnection()
        defer { connection.stop() }
        let state = CompanionAppState(daemonConnection: connection, preferences: isolatedPreferences())
        let today = state.glance.day.selectedDate
        XCTAssertTrue(handle("", keyCode: 123, state: state))
        XCTAssertNotEqual(state.glance.day.selectedDate, today)
        for key in ["i", "b", "s"] { XCTAssertFalse(handle(key, state: state)) }
        XCTAssertTrue(handle("", keyCode: 124, state: state))
        XCTAssertEqual(state.glance.day.selectedDate, today)
        XCTAssertFalse(handle("", keyCode: 124, state: state))
    }

    func testActiveSessionBlocksActionsAndDateNavigation() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        transport.timerStateFixture = ["state": "running", "sessionId": "keyboard-test", "adhoc": true]
        let state = CompanionAppState(daemonConnection: connection, preferences: isolatedPreferences())
        await state.timerService.refresh()
        XCTAssertTrue(state.hasActiveFocusSession)
        let date = state.glance.day.selectedDate
        for key in ["i", "b", "s"] { XCTAssertFalse(handle(key, state: state)) }
        XCTAssertFalse(handle("", keyCode: 123, state: state))
        XCTAssertEqual(state.glance.day.selectedDate, date)
    }

    private func handle(_ characters: String, keyCode: UInt16 = 0,
                        modifiers: NSEvent.ModifierFlags = [], state: CompanionAppState,
                        isEditing: Bool = false, isRepeat: Bool = false) -> Bool {
        let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers,
            timestamp: 0, windowNumber: 0, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: isRepeat, keyCode: keyCode)!
        return GlanceKeyboardActions.handle(event, state: state, model: state.glance, isEditing: isEditing)
    }
}
