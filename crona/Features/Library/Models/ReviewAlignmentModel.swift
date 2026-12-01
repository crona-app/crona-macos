import Combine
import Foundation

@MainActor
final class ReviewAlignmentModel: ObservableObject {
    @Published private(set) var daysState: ReviewAlignmentLoadState<[CronaDayAlignmentDay]> = .idle
    @Published private(set) var summaryState: ReviewAlignmentLoadState<CronaDayAlignmentSummary> = .idle
    @Published private(set) var previousSummaryState: ReviewAlignmentLoadState<CronaDayAlignmentSummary> = .idle
    @Published private(set) var loadedRange: ReviewRange?
    private(set) var isVisible = false
    private let connection: DaemonConnectionService
    private let reconcileSettings: @MainActor () async -> Bool
    private var generation = UUID()

    init(connection: DaemonConnectionService, reconcileSettings: @escaping @MainActor () async -> Bool) {
        self.connection = connection
        self.reconcileSettings = reconcileSettings
    }

    var currentScore: Int? { summaryState.value.flatMap { $0.status == .assessed ? $0.score : nil } }
    var comparisonDelta: Int? {
        guard let currentScore, let previous = previousSummaryState.value,
              previous.status == .assessed, let previousScore = previous.score else { return nil }
        return currentScore - previousScore
    }

    func setVisible(_ visible: Bool) {
        guard isVisible != visible else { return }
        isVisible = visible
        if !visible { invalidate() }
    }

    func invalidate() {
        generation = UUID()
        daysState = .idle
        summaryState = .idle
        previousSummaryState = .idle
    }

    func refresh(range: ReviewRange) async {
        guard isVisible else { return }
        generation = UUID()
        let token = generation
        loadedRange = range
        daysState = .loading
        summaryState = .loading
        previousSummaryState = .loading
        let ready = await reconcileSettings()
        guard valid(token, range) else { return }
        guard ready else {
            let error = "Could not refresh settings. Retry Day Alignment."
            daysState = .failed(error)
            summaryState = .failed(error)
            previousSummaryState = .failed(error)
            return
        }
        async let days: Void = loadDays(range: range, token: token)
        async let current: Void = loadSummary(range: range, token: token, previous: false)
        async let previous: Void = loadSummary(range: range, token: token, previous: true)
        _ = await (days, current, previous)
    }

    private func loadDays(range: ReviewRange, token: UUID) async {
        let state: ReviewAlignmentLoadState<[CronaDayAlignmentDay]>
        do {
            let rows = try await connection.withClient { try await $0.dayAlignmentRange(start: range.start, end: range.end) }
            let validRows = try DayAlignmentValidation.rows(rows, dates: Set(range.dates))
            state = .loaded(range.dates.compactMap { validRows[$0] })
        } catch { state = .failed(error.localizedDescription) }
        guard valid(token, range) else { return }
        daysState = state
    }

    private func loadSummary(range: ReviewRange, token: UUID, previous: Bool) async {
        let start = previous ? range.previousStart : range.start
        let end = previous ? range.previousEnd : range.end
        let state: ReviewAlignmentLoadState<CronaDayAlignmentSummary>
        do {
            let summary = try await connection.withClient { try await $0.dayAlignmentSummary(start: start, end: end) }
            state = .loaded(try DayAlignmentValidation.summary(summary, start: start, end: end))
        } catch { state = .failed(error.localizedDescription) }
        guard valid(token, range) else { return }
        if previous { previousSummaryState = state } else { summaryState = state }
    }

    private func valid(_ token: UUID, _ range: ReviewRange) -> Bool {
        isVisible && generation == token && loadedRange == range && !Task.isCancelled
    }
}
