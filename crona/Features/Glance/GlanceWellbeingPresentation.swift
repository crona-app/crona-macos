import Foundation

struct GlanceWellbeingMetric: Identifiable {
    enum Kind: String { case mood, energy, sleep, screen }
    let id: Kind
    let title: String
    let value: String
    let fraction: Double?
    let comparison: String
}

struct GlanceWellbeingPresentation {
    let checkIn: CronaDailyCheckIn?
    let rollup: CronaWellbeingRollup?
    let settings: CronaCoreSettings

    var metrics: [GlanceWellbeingMetric] {
        let sleepTarget = Double(settings.sleepTargetMinutes > 0 ? settings.sleepTargetMinutes : 480)
        let screenLimit = Double(settings.screenTimeLimitMinutes > 0 ? settings.screenTimeLimitMinutes : 240)
        let mood = checkIn.map { Double($0.mood) } ?? (checkIn == nil ? rollup?.averageMood : nil)
        let energy = checkIn.map { Double($0.energy) } ?? (checkIn == nil ? rollup?.averageEnergy : nil)
        let sleep = checkIn == nil ? rollup?.averageSleepHours : checkIn?.sleepHours
        let screen = checkIn == nil ? rollup?.averageScreenTimeMinutes : checkIn?.screenTimeMinutes.map(Double.init)
        return [
            metric(.mood, "Mood", value: mood, average: rollup?.averageMood, fraction: mood.map { $0 / 5 }, format: rating),
            metric(.energy, "Energy", value: energy, average: rollup?.averageEnergy, fraction: energy.map { $0 / 5 }, format: rating),
            metric(.sleep, "Sleep", value: sleep, average: rollup?.averageSleepHours,
                fraction: sleep.map { $0 * 60 / sleepTarget }, format: { duration($0 * 60) }),
            metric(.screen, "Screen left", value: screen.map { screenLimit - $0 },
                average: rollup?.averageScreenTimeMinutes.map { screenLimit - $0 },
                fraction: screen.map { (screenLimit - $0) / screenLimit }, format: remaining)
        ]
    }

    private func metric(_ kind: GlanceWellbeingMetric.Kind, _ title: String, value: Double?,
                        average: Double?, fraction: Double?, format: (Double) -> String) -> GlanceWellbeingMetric {
        GlanceWellbeingMetric(id: kind, title: title, value: value.map(format) ?? "—",
            fraction: fraction.map { min(1, max(0, $0)) },
            comparison: checkIn == nil ? "7d average" : average.map { "7d \(averageRating($0, kind: kind, format: format))" } ?? "No 7d average")
    }

    private func averageRating(_ value: Double, kind: GlanceWellbeingMetric.Kind, format: (Double) -> String) -> String {
        if kind == .mood || kind == .energy { return String(format: "%.1f/5", value) }
        return format(value)
    }

    private func rating(_ value: Double) -> String {
        checkIn == nil ? String(format: "%.1f/5", value) : "\(Int(value))/5"
    }

    private func duration(_ minutes: Double) -> String {
        MenuBarTextFormatter.formatMinutes(Int(minutes.rounded()))
    }

    private func remaining(_ minutes: Double) -> String {
        minutes < 0 ? "+\(duration(-minutes))" : duration(minutes)
    }
}
