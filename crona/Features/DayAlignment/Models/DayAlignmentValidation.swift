import Foundation

@MainActor
enum DayAlignmentValidation {
    static func rows(_ rows: [CronaDayAlignmentDay], dates: Set<String>) throws -> [String: CronaDayAlignmentDay] {
        var result: [String: CronaDayAlignmentDay] = [:]
        for row in rows {
            guard result[row.date] == nil else { throw invalid("Duplicate alignment day.") }
            if let score = row.score, !(0...100).contains(score) { throw invalid("Invalid alignment score.") }
            for percent in [row.planPercent, row.rhythmPercent].compactMap({ $0 }) {
                guard percent.isFinite, (0...100).contains(percent) else { throw invalid("Invalid alignment percentage.") }
            }
            if row.status == .assessed {
                guard row.score != nil, row.planPercent != nil, row.rhythmPercent != nil, row.workDataComplete else {
                    throw invalid("Assessed alignment is incomplete.")
                }
            }
            let formatter = ISO8601DateFormatter()
            for bound in [row.reportStart, row.reportEnd, row.windowStart, row.windowEnd] where !bound.isEmpty {
                if formatter.date(from: bound) == nil {
                    formatter.formatOptions.insert(.withFractionalSeconds)
                    guard formatter.date(from: bound) != nil else { throw invalid("Invalid alignment time boundary.") }
                    formatter.formatOptions.remove(.withFractionalSeconds)
                }
            }
            result[row.date] = row
        }
        guard dates.isSubset(of: Set(result.keys)) else { throw invalid("Alignment response omitted a requested day. Retry to refresh.") }
        return result.filter { dates.contains($0.key) }
    }

    static func summary(_ summary: CronaDayAlignmentSummary, start: String, end: String) throws -> CronaDayAlignmentSummary {
        guard summary.startDate == start, summary.endDate == end else { throw invalid("Alignment response has the wrong date range.") }
        guard summary.algorithmVersion == "day_alignment_v2" else { throw invalid("Unsupported Day Alignment algorithm.") }
        guard [summary.assessedDays, summary.planAssessedDays, summary.rhythmAssessedDays, summary.awayDays,
               summary.unassessedDays, summary.futureDays].allSatisfy({ $0 >= 0 }) else { throw invalid("Invalid alignment day counts.") }
        if let score = summary.score, !(0...100).contains(score) { throw invalid("Invalid alignment score.") }
        for percent in [summary.planPercent, summary.rhythmPercent].compactMap({ $0 }) {
            guard percent.isFinite, (0...100).contains(percent) else { throw invalid("Invalid alignment percentage.") }
        }
        return summary
    }

    private static func invalid(_ message: String) -> NSError {
        NSError(domain: "DayAlignment", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
}
