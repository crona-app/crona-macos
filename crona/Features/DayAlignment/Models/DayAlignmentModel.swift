import Combine
import Foundation

@MainActor
final class DayAlignmentModel: ObservableObject {
    @Published private(set) var selectedState: DayAlignmentLoadState = .idle
    @Published private(set) var todayState: DayAlignmentLoadState = .idle
    @Published private(set) var cacheRevision = 0
    var selectedDay: CronaDayAlignmentDay? { selectedState.day }
    var todayDay: CronaDayAlignmentDay? { todayState.day }
    private(set) var isActive = false
    private let connection: DaemonConnectionService
    private let reconcileSettings: @MainActor () async -> Bool
    private var observer: DayAlignmentInvalidation?
    private var cache = DayAlignmentCache()
    private var selectedDate = ""
    private var calendarDates: [String] = []
    private var generation = UUID()
    private var selectedRequest = UUID()
    private var todayRequest = UUID()
    private var calendarRequest = UUID()
    private var reloadTask: Task<Void, Never>?
    private var settingsPending = false
    private var settingsTask: Task<Bool, Never>?
    private var settingsTaskGeneration: UUID?
    private var today: String { connection.currentDate.isEmpty ? DailyFocusService.todayString() : connection.currentDate }

    init(connection: DaemonConnectionService, reconcileSettings: @escaping @MainActor () async -> Bool) {
        self.connection = connection
        self.reconcileSettings = reconcileSettings
        observer = DayAlignmentInvalidation(connection: connection) { [weak self] settingsChanged in
            self?.invalidate(settingsChanged: settingsChanged)
        }
    }

    func state(for date: String) -> DayAlignmentLoadState { cache[date] ?? .idle }

    func setActive(_ active: Bool) {
        guard active != isActive else { return }
        isActive = active
        generation = UUID()
        reloadTask?.cancel()
        if active {
            invalidate(settingsChanged: settingsPending)
        } else {
            settingsTask?.cancel()
            settingsTask = nil
            cache.removeAll()
            calendarDates = []
            selectedState = .idle
            todayState = .idle
            cacheRevision += 1
        }
    }

    func select(date: String) async {
        selectedDate = date
        guard isActive else { return }
        refreshProtection()
        selectedRequest = UUID()
        let request = selectedRequest
        let epoch = generation
        selectedState = .loading
        guard await ready(generation: epoch), selectedRequest == request else { return }
        let state = await load(date: date)
        guard isActive, generation == epoch, selectedRequest == request, !Task.isCancelled else { return }
        cache[date] = state
        selectedState = state
        cacheRevision += 1
    }

    func refreshToday() async {
        guard isActive else { return }
        let date = today
        todayRequest = UUID()
        let request = todayRequest
        let epoch = generation
        todayState = .loading
        refreshProtection()
        guard await ready(generation: epoch), todayRequest == request else { return }
        let state = await load(date: date)
        guard isActive, generation == epoch, todayRequest == request, today == date, !Task.isCancelled else { return }
        cache[date] = state
        todayState = state
        cacheRevision += 1
    }

    func setCalendarDates(_ dates: [String]) async {
        calendarDates = Array(Set(dates)).sorted()
        refreshProtection()
        await prefetch(dates: calendarDates)
    }

    func clearCalendarDates() {
        calendarDates = []
        calendarRequest = UUID()
        refreshProtection()
    }

    func prefetch(dates: [String]) async {
        guard isActive, let start = dates.min(), let end = dates.max() else { return }
        calendarRequest = UUID()
        let request = calendarRequest
        let epoch = generation
        refreshProtection()
        guard await ready(generation: epoch), calendarRequest == request else { return }
        for date in dates { cache[date] = .loading }
        cacheRevision += 1
        let states: [String: DayAlignmentLoadState]
        do {
            let rows = try await connection.withClient { try await $0.dayAlignmentRange(start: start, end: end) }
            states = try DayAlignmentValidation.rows(rows, dates: Set(dates)).mapValues { .loaded($0) }
        } catch { states = Dictionary(uniqueKeysWithValues: Set(dates).map { ($0, .failed(error.localizedDescription)) }) }
        guard isActive, epoch == generation, request == calendarRequest, !Task.isCancelled else { return }
        for (date, state) in states { cache[date] = state }
        cacheRevision += 1
    }

    func invalidate(settingsChanged: Bool = false) {
        generation = UUID()
        settingsPending = settingsPending || settingsChanged
        cache.removeAll()
        cacheRevision += 1
        reloadTask?.cancel()
        guard isActive else { selectedState = .idle; todayState = .idle; return }
        selectedState = .loading
        todayState = .loading
        let epoch = generation
        reloadTask = Task { [weak self] in
            guard let self, epoch == generation, !Task.isCancelled,
                  await ready(generation: epoch) else { return }
            async let selected: Void = selectedDate.isEmpty ? () : select(date: selectedDate)
            async let current: Void = refreshToday()
            async let calendar: Void = prefetch(dates: calendarDates)
            _ = await (selected, current, calendar)
        }
    }

    private func refreshProtection() {
        cache.protectedDates = Set((calendarDates + [selectedDate, today]).filter { !$0.isEmpty })
    }

    private func ready(generation epoch: UUID) async -> Bool {
        guard isActive, generation == epoch, !Task.isCancelled else { return false }
        guard settingsPending else { return true }
        let task: Task<Bool, Never>
        if let current = settingsTask, settingsTaskGeneration == epoch { task = current }
        else {
            task = Task { await reconcileSettings() }
            settingsTask = task
            settingsTaskGeneration = epoch
        }
        let success = await task.value
        guard isActive, generation == epoch, !Task.isCancelled else { return false }
        if success {
            settingsPending = false
            settingsTask = nil
            return true
        }
        let error = DayAlignmentLoadState.failed("Could not refresh settings. Retry Day Alignment.")
        selectedState = error
        todayState = error
        for date in calendarDates + [selectedDate, today] where !date.isEmpty { cache[date] = error }
        cacheRevision += 1
        settingsTask = nil
        return false
    }

    private func load(date: String) async -> DayAlignmentLoadState {
        do {
            let rows = try await connection.withClient { try await $0.dayAlignmentRange(start: date, end: date) }
            let validated = try DayAlignmentValidation.rows(rows, dates: [date])
            guard let day = validated[date] else { return .failed("Alignment day unavailable.") }
            return .loaded(day)
        } catch { return .failed(error.localizedDescription) }
    }

    deinit { reloadTask?.cancel() }
}
