import AppKit

/// Unmodified action keys belong to the overview, never to an editor or open card.
@MainActor
enum GlanceKeyboardActions {
    static func handle(_ event: NSEvent, state: CompanionAppState, model: GlanceModel,
                       isEditing: Bool) -> Bool {
        guard !isEditing, !event.isARepeat,
              event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
              !state.hasActiveFocusSession, !state.isPopoverModalPresented,
              !state.habitEditor.isPresented, state.habitEditor.actionEditor == nil,
              state.popoverDetailsRoute == nil, !state.isStartingFocus,
              !model.showsCustomization, !model.showsSetup, !model.showsCapture,
              !model.showsWellbeingCheckIn, !model.isStarting else { return false }

        switch event.keyCode {
        case 123:
            model.day.showPreviousDay()
            return true
        case 124:
            guard model.day.canShowNextDay else { return false }
            model.day.showNextDay()
            return true
        default:
            break
        }

        guard model.day.isToday, !model.isSelectedDayAway else { return false }
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "i": state.issueCreator.presentCreator()
        case "b": model.toggleCapture()
        case "s": model.prepare()
        default: return false
        }
        return true
    }
}
