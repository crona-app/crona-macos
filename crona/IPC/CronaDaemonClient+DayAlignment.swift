import Foundation

extension CronaDaemonClient {
    func dayAlignmentRange(start: String, end: String) async throws -> [CronaDayAlignmentDay] {
        try await request(method: "dashboard.day_alignment_range",
            params: AnyEncodable(CronaDateRangeQuery(start: start, end: end)))
    }

    func dayAlignmentSummary(start: String, end: String) async throws -> CronaDayAlignmentSummary {
        try await request(method: "dashboard.day_alignment",
            params: AnyEncodable(CronaDateRangeQuery(start: start, end: end)))
    }
}
