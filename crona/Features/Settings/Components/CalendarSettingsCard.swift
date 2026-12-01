import SwiftUI

struct CalendarSettingsCard: View {
    @ObservedObject var service: CoreSettingsService
    @ObservedObject var connection: DaemonConnectionService

    var body: some View {
        SettingsCard("Calendar") {
            SettingsToggleRow(title: "Show Heatmap",
                subtitle: "Shade activity days in calendars across Crona.",
                isOn: Binding(get: { service.settings.calendarHeatmap },
                    set: { value in
                        Task { await service.patch(key: "calendarHeatmap", value: .bool(value)) }
                    }))
            SettingsPickerRow(title: "Calendar Metric",
                subtitle: "Show Day Alignment or worked time, excluding breaks.",
                selection: Binding(get: { service.settings.calendarMetric },
                    set: { value in
                        Task { await service.patch(key: "calendarMetric", value: .string(value.rawValue)) }
                    })) {
                ForEach(CalendarMetric.allCases) { metric in
                    Text(metric.title).tag(metric)
                }
            }
            Text("Shared with the TUI. Worked-time shading is green through 8h, yellow at 16h, and red at 24h.")
                .font(.caption).foregroundStyle(.secondary)
            if let error = service.lastErrorDescription {
                Text(error).font(.caption).foregroundStyle(PopupVisualTheme.semantic(.error))
            }
        }
        .disabled(service.isSaving || connection.connectionState != .connected)
    }
}
