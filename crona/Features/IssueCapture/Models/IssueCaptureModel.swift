import Combine
import Foundation
import OSLog

/// Turns pasted lines into issue proposals as the user types, then imports them in one call.
@MainActor
final class IssueCaptureModel: ObservableObject {
    private let daemonConnection: DaemonConnectionService
    private let onImported: () async -> Void
    private let debounce: Duration
    private var parseTask: Task<Void, Never>?
    /// The text the current proposals were parsed from; import waits until it matches what is on screen.
    private var parsedText: String?
    private let logger = Logger(subsystem: "com.crona.macos", category: "issueCapture")

    @Published var text = "" {
        didSet {
            guard text != oldValue else { return }
            scheduleParse()
        }
    }
    @Published private(set) var proposals: [CronaCaptureProposal] = []
    @Published private(set) var isParsing = false
    @Published private(set) var isImporting = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var isPresented = false

    init(
        daemonConnection: DaemonConnectionService,
        onImported: @escaping () async -> Void,
        debounce: Duration = .milliseconds(400)
    ) {
        self.daemonConnection = daemonConnection
        self.onImported = onImported
        self.debounce = debounce
    }

    deinit {
        parseTask?.cancel()
    }

    var needsIssueBullets: Bool {
        parsedText == text && proposals.isEmpty && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var importableCount: Int { proposals.filter(\.isImportable).count }

    var canImport: Bool {
        !proposals.isEmpty && importableCount == proposals.count && !isImporting && parsedText == text
    }

    static func importButtonTitle(count: Int) -> String {
        count == 1 ? "Import 1 Issue" : "Import \(count) Issues"
    }

    func present() {
        errorMessage = nil
        isPresented = true
    }

    func dismiss() {
        // Closing mid-import would hide a failure and lose the text.
        guard !isImporting else { return }
        isPresented = false
        text = ""
        parseTask?.cancel()
        parseTask = nil
        proposals = []
        parsedText = nil
        isParsing = false
        errorMessage = nil
    }

    func parseNow() async {
        parseTask?.cancel()
        parseTask = nil
        await parse(text)
    }

    func importAll() async -> Bool {
        guard canImport else { return false }
        isImporting = true
        errorMessage = nil
        do {
            let proposals = self.proposals
            _ = try await daemonConnection.withClient { try await $0.importCapture(proposals) }
            isImporting = false
        } catch {
            isImporting = false
            logger.error("Capture import failed: \(error.localizedDescription, privacy: .private)")
            errorMessage = error.localizedDescription
            return false
        }
        await onImported()
        dismiss()
        return true
    }

    private func scheduleParse() {
        parseTask?.cancel()
        let snapshot = text
        let delay = debounce
        parseTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            await self?.parse(snapshot)
        }
    }

    private func parse(_ snapshot: String) async {
        guard !snapshot.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            proposals = []
            parsedText = nil
            isParsing = false
            errorMessage = nil
            return
        }
        isParsing = true
        defer { if snapshot == text { isParsing = false } }
        do {
            let parsed = try await daemonConnection.withClient { try await $0.parseCapture(text: snapshot) }
            guard snapshot == text else { return }
            proposals = parsed
            parsedText = snapshot
            errorMessage = nil
        } catch {
            guard snapshot == text else { return }
            proposals = []
            parsedText = nil
            errorMessage = error.localizedDescription
        }
    }
}
