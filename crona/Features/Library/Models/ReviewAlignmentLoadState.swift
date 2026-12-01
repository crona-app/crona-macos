import Foundation

enum ReviewAlignmentLoadState<Value: Equatable>: Equatable {
    case idle
    case loading
    case loaded(Value)
    case failed(String)
    var value: Value? {
        if case .loaded(let value) = self { return value }
        return nil
    }
    var error: String? {
        if case .failed(let message) = self { return message }
        return nil
    }
}

enum ReviewAlignmentEndpoint: String, CaseIterable, Identifiable {
    case days, summary, previous
    var id: Self { self }
}

struct ReviewAlignmentSummaryPresentation {
    let summary: CronaDayAlignmentSummary
    var scoreText: String {
        guard summary.status == .assessed else { return summary.status == .away ? "Away" : "—" }
        return summary.score.map(String.init) ?? "—"
    }
    var componentCountsText: String {
        "Plan: \(summary.planAssessedDays) days · Rhythm: \(summary.rhythmAssessedDays) days"
    }
}
