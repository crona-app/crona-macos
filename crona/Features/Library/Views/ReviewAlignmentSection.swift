import Charts
import SwiftUI

struct ReviewAlignmentSection: View {
    @ObservedObject var model: ReviewAlignmentModel
    let range: ReviewRange
    let displayDate: (String) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Day Alignment").font(.title3.bold()).help(DayAlignmentPresentation.historyHelp)
            if model.loadedRange != range {
                ProgressView().controlSize(.small)
            } else {
                if let summary = model.summaryState.value {
                    summaryGauges(summary)
                    HStack(spacing: 20) {
                        Text("\(summary.assessedDays) assessed \(summary.assessedDays == 1 ? "day" : "days")")
                        Text("Plan: \(summary.planAssessedDays) days · Rhythm: \(summary.rhythmAssessedDays) days")
                    }.font(.caption).foregroundStyle(.secondary)
                    if let delta = model.comparisonDelta {
                        Text("\(delta >= 0 ? "+" : "")\(delta) percentage points vs previous period")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    if let previous = model.previousSummaryState.value {
                        Text("Previous period: \(ReviewAlignmentSummaryPresentation(summary: previous).scoreText) · \(previous.assessedDays) assessed days · \(ReviewAlignmentSummaryPresentation(summary: previous).componentCountsText)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    if summary.provisional {
                        Text("Today so far · finished sessions only").font(.caption).foregroundStyle(.secondary)
                    }
                    if summary.reasons.contains("overlap_counted_once") {
                        Text("Overlapping time counted once").font(.caption).foregroundStyle(.secondary)
                    }
                } else if case .loading = model.summaryState {
                    ProgressView().controlSize(.small)
                }
                if let days = model.daysState.value {
                    let points = ReviewAlignmentSeries.points(dates: range.dates, days: days)
                    if points.isEmpty {
                        Text("No assessed alignment days in this period.").foregroundStyle(.secondary)
                    } else {
                        Chart(points) { point in
                            LineMark(x: .value("Date", point.date), y: .value("Alignment", point.score),
                                series: .value("Run", point.run))
                            PointMark(x: .value("Date", point.date), y: .value("Alignment", point.score))
                        }
                        .chartYScale(domain: 0...100)
                        .chartXAxis(.hidden)
                        .reviewChartHover(dates: range.dates) { date in
                            let day = days.first { $0.date == date }
                            let presentation = DayAlignmentPresentation(state: day.map { .loaded($0) } ?? .failed("Day unavailable"))
                            return ReviewChartReadout(date: displayDate(date), isAway: day?.status == .away,
                                values: [
                                    .init(label: "Alignment", text: presentation.score.map { "\($0)/100 · \(presentation.message)" } ?? presentation.message,
                                        plotValue: presentation.score.map(Double.init)),
                                    .init(label: "Plan", text: presentation.planText, plotValue: nil),
                                    .init(label: "Rhythm", text: presentation.rhythmText, plotValue: nil)
                                ])
                        }
                        .frame(height: 140)
                    }
                }
                ForEach(ReviewAlignmentEndpoint.allCases) { endpoint in
                    if let error = error(for: endpoint) {
                        LibraryErrorView(message: error) { Task { await model.retry(endpoint) } }
                    }
                }
            }
        }
    }

    private func error(for endpoint: ReviewAlignmentEndpoint) -> String? {
        switch endpoint {
        case .days: return model.daysState.error
        case .summary: return model.summaryState.error
        case .previous: return model.previousSummaryState.error
        }
    }

    private func summaryGauges(_ summary: CronaDayAlignmentSummary) -> some View {
        let hasComponents = summary.status == .assessed || summary.status == .partial
        let score = model.currentScore
        let plan = hasComponents ? summary.planPercent : nil
        let rhythm = hasComponents ? summary.rhythmPercent : nil
        return HStack(spacing: 8) {
            AlignmentGauge(title: "Alignment", value: score.map(String.init) ?? (summary.status == .away ? "Away" : "—"),
                fraction: score.map { Double($0) / 100 })
            AlignmentGauge(title: "Plan", value: plan.map { String(format: "%.0f%%", $0) } ?? "—", fraction: plan.map { $0 / 100 })
            AlignmentGauge(title: "Rhythm", value: rhythm.map { String(format: "%.0f%%", $0) } ?? "—", fraction: rhythm.map { $0 / 100 })
        }.frame(maxWidth: 420)
    }
}
