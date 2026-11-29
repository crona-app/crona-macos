import Foundation

/// Wellbeing fields of the daemon's metrics rollup; averages omit unrecorded values.
struct CronaWellbeingRollup: Codable, Equatable {
    let averageMood: Double?
    let averageEnergy: Double?
    let averageSleepHours: Double?
    let averageScreenTimeMinutes: Double?
}

extension CronaDaemonClient {
    func wellbeingRollup(start: String, end: String) async throws -> CronaWellbeingRollup {
        try await request(method: "metrics.rollup", params: AnyEncodable(CronaDateRangeQuery(start: start, end: end)))
    }
}
