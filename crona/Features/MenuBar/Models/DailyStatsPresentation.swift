import Foundation

struct DailyStatsPresentation {
    let metrics: CronaDailyMetricsDay
    var averageSessionSeconds: Int? {
        guard metrics.sessionCount > 0 else { return nil }
        return max(0, metrics.workedSeconds) / metrics.sessionCount
    }
    var issuesFraction: Double {
        guard metrics.totalIssues > 0 else { return 0 }
        return Double(max(0, metrics.completedIssues)) / Double(metrics.totalIssues)
    }
    var habitsFraction: Double {
        guard metrics.habitDueCount > 0 else { return 0 }
        return Double(max(0, metrics.habitCompletedCount)) / Double(metrics.habitDueCount)
    }
}
