import Foundation

struct CronaDayAlignmentStatus: RawRepresentable, Codable, Equatable, Hashable {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
    static let assessed = Self(rawValue: "assessed")
    static let partial = Self(rawValue: "partial")
    static let notAssessed = Self(rawValue: "not_assessed")
    static let away = Self(rawValue: "away")
    static let future = Self(rawValue: "future")
}

struct CronaDayAlignmentDay: Codable, Equatable, Identifiable {
    var id: String { date }
    let date: String
    let score: Int?
    let planPercent: Double?
    let rhythmPercent: Double?
    let status: CronaDayAlignmentStatus
    let reasons: [String]
    let workedSeconds: Int
    let plannedWorkedSeconds: Int
    let insideWindowSeconds: Int
    let unlocatedWorkSeconds: Int
    let provisional: Bool
    let workDataComplete: Bool
    let boundaryBasis: String
    let timezone: String
    let reportStart: String
    let reportEnd: String
    let windowStart: String
    let windowEnd: String
}

struct CronaDayAlignmentSummary: Codable, Equatable {
    let startDate: String
    let endDate: String
    let algorithmVersion: String
    let score: Int?
    let planPercent: Double?
    let rhythmPercent: Double?
    let status: CronaDayAlignmentStatus
    let assessedDays: Int
    let planAssessedDays: Int
    let rhythmAssessedDays: Int
    let awayDays: Int
    let unassessedDays: Int
    let futureDays: Int
    let boundaryBasis: String
    let provisional: Bool
    var reasons: [String] { wireReasons ?? [] }
    private let wireReasons: [String]?

    private enum CodingKeys: String, CodingKey {
        case startDate, endDate, algorithmVersion, score, planPercent, rhythmPercent, status
        case assessedDays, planAssessedDays, rhythmAssessedDays, awayDays, unassessedDays, futureDays
        case boundaryBasis, provisional
        case wireReasons = "reasons"
    }
}
