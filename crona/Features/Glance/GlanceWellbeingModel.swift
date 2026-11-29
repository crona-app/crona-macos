import Combine
import Foundation

@MainActor
final class GlanceWellbeingModel: ObservableObject {
    @Published private(set) var date = ""
    @Published private(set) var rollup: CronaWellbeingRollup?
    @Published private(set) var isLoading = false
    @Published private(set) var error: String?
    private let connection: DaemonConnectionService
    private var generation = 0

    init(daemonConnection: DaemonConnectionService) {
        connection = daemonConnection
    }

    func refresh(date: String) async {
        generation += 1
        let requestGeneration = generation
        if self.date != date { rollup = nil }
        self.date = date
        isLoading = true
        error = nil
        do {
            guard let start = CronaCalendarDate.adding(days: -6, to: date) else {
                error = "Invalid selected date."
                isLoading = false
                return
            }
            let result = try await connection.withClient { try await $0.wellbeingRollup(start: start, end: date) }
            guard requestGeneration == generation else { return }
            rollup = result
        } catch {
            guard requestGeneration == generation else { return }
            self.error = error.localizedDescription
        }
        isLoading = false
    }
}
