import Foundation
@testable import crona

@MainActor
enum DayAlignmentFixtures {
    static func dayJSON(date: String = "2001-02-03", score: Int? = 88, plan: Double? = 75,
                        rhythm: Double? = 100, status: String = "assessed", reasons: [String] = [],
                        complete: Bool = true, provisional: Bool = false) -> [String: Any] {
        ["date": date, "score": score.map { $0 as Any } ?? NSNull(),
         "planPercent": plan.map { $0 as Any } ?? NSNull(), "rhythmPercent": rhythm.map { $0 as Any } ?? NSNull(),
         "status": status, "reasons": reasons, "workedSeconds": 14_400, "plannedWorkedSeconds": 10_800,
         "insideWindowSeconds": 14_400, "unlocatedWorkSeconds": complete ? 0 : 600,
         "provisional": provisional, "workDataComplete": complete, "boundaryBasis": "current_settings",
         "timezone": "UTC", "reportStart": "2001-02-03T09:00:00Z", "reportEnd": "2001-02-04T09:00:00Z",
         "windowStart": "2001-02-03T09:00:00Z", "windowEnd": "2001-02-03T18:00:00Z"]
    }

    static func day(date: String = "2001-02-03", score: Int? = 88, plan: Double? = 75,
                    rhythm: Double? = 100, status: String = "assessed", reasons: [String] = [],
                    complete: Bool = true, provisional: Bool = false) throws -> CronaDayAlignmentDay {
        try JSONDecoder().decode(CronaDayAlignmentDay.self, from: JSONSerialization.data(withJSONObject:
            dayJSON(date: date, score: score, plan: plan, rhythm: rhythm, status: status,
                reasons: reasons, complete: complete, provisional: provisional)))
    }

    static func summaryJSON(start: String = "2001-02-03", end: String = "2001-02-03", score: Int? = 88,
                            algorithm: String = "day_alignment_v2") -> [String: Any] {
        ["startDate": start, "endDate": end, "score": score.map { $0 as Any } ?? NSNull(),
         "planPercent": 75.0, "rhythmPercent": 100.0, "status": score == nil ? "partial" : "assessed",
         "reasons": NSNull(), "algorithmVersion": algorithm, "assessedDays": score == nil ? 0 : 1,
         "planAssessedDays": 1, "rhythmAssessedDays": 1, "awayDays": 0, "unassessedDays": score == nil ? 1 : 0,
         "futureDays": 0, "boundaryBasis": "current_settings", "provisional": false]
    }
}
