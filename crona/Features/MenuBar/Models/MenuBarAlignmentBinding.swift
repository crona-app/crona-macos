import Combine

@MainActor
final class MenuBarAlignmentBinding {
    private var subscription: AnyCancellable?
    init(model: DayAlignmentModel, onChange: @escaping () -> Void) {
        subscription = model.$todayState.dropFirst().sink { _ in onChange() }
    }
}
