import AppKit
import Combine

@MainActor
final class DayAlignmentInvalidation {
    private var subscriptions: Set<AnyCancellable> = []
    static let events: Set<String> = [
        "settings.changed", "issue.created", "issue.updated", "issue.deleted", "repo.deleted", "stream.deleted",
        "session.ended", "session.history_changed", "day.start", "day.end", "data.reset"
    ]

    init(connection: DaemonConnectionService, changed: @escaping (Bool) -> Void) {
        NotificationCenter.default.publisher(for: .cronaDaemonEventReceived)
            .compactMap { $0.object as? CronaProtocolEvent }
            .filter { Self.events.contains($0.type) }
            .sink { changed($0.type == "settings.changed" || $0.type == "data.reset") }
            .store(in: &subscriptions)
        connection.$connectionState.removeDuplicates().dropFirst()
            .sink { _ in changed(true) }.store(in: &subscriptions)
        connection.$currentDate.removeDuplicates().dropFirst()
            .sink { _ in changed(true) }.store(in: &subscriptions)
        connection.$timezone.removeDuplicates().dropFirst()
            .sink { _ in changed(true) }.store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { _ in changed(true) }.store(in: &subscriptions)
    }
}
