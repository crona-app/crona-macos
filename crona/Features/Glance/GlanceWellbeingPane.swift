import SwiftUI

struct GlanceWellbeingPane: View {
    let state: CompanionAppState
    let isToday: Bool
    let stats: PopoverStatsService
    private let date: String
    @Binding var showsCheckIn: Bool
    @ObservedObject private var summary: GlanceWellbeingModel
    @ObservedObject private var settings: CoreSettingsService
    @StateObject private var wellbeing: WellbeingService

    init(state: CompanionAppState, day: PopoverDayModel, stats: PopoverStatsService, showsCheckIn: Binding<Bool>) {
        self.state = state
        self.stats = stats
        _showsCheckIn = showsCheckIn
        isToday = day.isToday
        date = day.selectedDate
        summary = state.glanceWellbeing
        settings = state.coreSettingsService
        _wellbeing = StateObject(wrappedValue: WellbeingService(
            daemonConnection: state.daemonConnection, selectedDate: day.selectedDate
        ))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(wellbeing.snapshot.checkIn == nil ? "7-day averages" : "Daily check-in")
                        .font(.subheadline.weight(.semibold))
                    if wellbeing.snapshot.checkIn == nil {
                        Text(wellbeing.snapshot.lastErrorDescription == nil ? "No check-in recorded for this day" : "Check-in unavailable")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                if wellbeing.snapshot.isLoading || summary.isLoading {
                    ProgressView().controlSize(.small)
                }
                Button(wellbeing.snapshot.checkIn == nil ? "Check In" : "Edit Check-In") {
                    showsCheckIn = true
                }
                .buttonStyle(GlanceButtonStyle())
                .disabled(wellbeing.snapshot.isLoading)
                .fixedSize()
                .popover(isPresented: $showsCheckIn) {
                    ScrollView {
                        WellbeingTabView(appState: state, service: wellbeing,
                            onSaved: { Task { await summary.refresh(date: date) } },
                            embeddedDayIsToday: isToday, stats: stats)
                            .padding(20)
                    }
                    .frame(width: 460, height: 500)
                }
            }
            HStack(alignment: .top, spacing: 8) {
                ForEach(presentation.metrics) { metric in
                    GlanceWellbeingGauge(metric: metric)
                }
            }
            if let score = wellbeing.snapshot.checkIn?.sleepScore {
                Text("Sleep score \(score)/100").font(.caption).foregroundStyle(.secondary)
            }
            if let notes = wellbeing.snapshot.checkIn?.notes, !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(notes).font(.caption).foregroundStyle(.secondary)
                    .lineLimit(3).help(notes)
            }
            if summary.date == date, summary.error != nil {
                Text("7-day averages unavailable").font(.caption).foregroundStyle(.secondary)
            }
        }
        .task {
            async let checkIn: Void = wellbeing.refresh()
            async let averages: Void = summary.refresh(date: date)
            _ = await (checkIn, averages)
        }
        .onDisappear { showsCheckIn = false }
    }

    private var presentation: GlanceWellbeingPresentation {
        GlanceWellbeingPresentation(checkIn: wellbeing.snapshot.checkIn,
            rollup: summary.date == date ? summary.rollup : nil, settings: settings.settings)
    }
}
