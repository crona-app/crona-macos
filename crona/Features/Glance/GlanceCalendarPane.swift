import SwiftUI

struct GlanceCalendarPane: View {
    @ObservedObject var day: PopoverDayModel
    @ObservedObject var stats: PopoverStatsService
    let today: String
    @ObservedObject var coreSettings: CoreSettingsService
    @ObservedObject var alignment: DayAlignmentModel
    private var settings: CronaCoreSettings { coreSettings.settings }
    @State private var showsMonth = false
    @State private var month: Date = Date()

    private var calendar: Calendar { Calendar.current }
    private var days: [Date] {
        let start = calendar.dateInterval(of: .month, for: month)!.start
        let offset = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        let count = calendar.range(of: .day, in: .month, for: start)!.count
        let cells = ((offset + count + 6) / 7) * 7
        return (0..<cells).compactMap { calendar.date(byAdding: .day, value: $0 - offset, to: start) }
    }
    private var visibleDays: [Date] {
        guard !showsMonth else { return days }
        let selected = CronaCalendarDate.date(from: day.selectedDate) ?? month
        let start = calendar.dateInterval(of: .weekOfYear, for: selected)?.start ?? selected
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }
    private var dateKey: String { CronaCalendarDate.string(from: month) }
    private var visibleDateKeys: [String] {
        visibleDays.map { CronaCalendarDate.string(from: $0) }.filter { $0 <= today }
    }

    private var canMoveForward: Bool {
        if showsMonth { return dateKey.prefix(7) < today.prefix(7) }
        guard let last = visibleDays.last else { return false }
        return CronaCalendarDate.string(from: last) < today
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                CalendarRetryButton(alignment: alignment, stats: stats, dates: visibleDateKeys)
                Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Button {
                    showsMonth.toggle()
                    month = CronaCalendarDate.date(from: day.selectedDate) ?? month
                } label: {
                    HStack(spacing: 5) {
                        Text(month.formatted(.dateTime.month(.wide).year()))
                        Image(systemName: showsMonth ? "chevron.up" : "chevron.down")
                            .font(.caption2)
                    }
                    .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.plain)
                .help(showsMonth ? "Show week" : "Show month")
                Spacer()
                Button { shift(1) } label: { Image(systemName: "chevron.right") }
                    .disabled(!canMoveForward)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                ForEach(0..<7) { index in
                    Text(calendar.veryShortWeekdaySymbols[(calendar.firstWeekday - 1 + index) % 7])
                        .font(.caption2).foregroundStyle(.secondary)
                }
                ForEach(visibleDays, id: \.self) { date in
                    let key = CronaCalendarDate.string(from: date)
                    let isAway = CalendarDayPresentation.isAway(date: key, today: today, settings: settings)
                    let presentation = CalendarDayPresentation(metric: settings.calendarMetric,
                        snapshot: stats.cachedSnapshot(for: key), alignment: alignment.state(for: key),
                        isAway: isAway, isFuture: key > today)
                    let selected = key == day.selectedDate
                    Button { day.select(key) } label: {
                        VStack(spacing: 3) {
                            HStack(spacing: 1) {
                                Text("\(calendar.component(.day, from: date))").font(.caption2.bold())
                            }
                            CalendarMetricView(presentation: presentation)
                        }.frame(maxWidth: .infinity).padding(.vertical, 5)
                            .background {
                                if presentation.isAway {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(PopupVisualTheme.semantic(.success).opacity(0.12))
                                } else {
                                    CalendarHeatmap(intensity: key <= today ? presentation.intensity : nil,
                                        enabled: settings.calendarHeatmap, metric: settings.calendarMetric)
                                }
                            }
                            .background(selected ? PopupVisualTheme.selectedControlBackground : .clear, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(key == today ? PopupVisualTheme.semantic(.focus) : .clear))
                            .opacity(!showsMonth || calendar.isDate(date, equalTo: month, toGranularity: .month) ? 1 : 0.35)
                    }.buttonStyle(.plain).disabled(key > today)
                        .accessibilityLabel("\(key), \(presentation.accessibilityValue)")
                }
            }
        }
        .onAppear { month = CronaCalendarDate.date(from: day.selectedDate) ?? Date() }
        .onChange(of: day.selectedDate) { _, value in month = CronaCalendarDate.date(from: value) ?? month }
        .task(id: visibleDateKeys) {
            async let metrics: Void = stats.prefetchCalendarDates(visibleDateKeys)
            async let days: Void = alignment.setCalendarDates(visibleDateKeys)
            _ = await (metrics, days)
        }
        .onDisappear { alignment.clearCalendarDates() }
    }

    private func shift(_ count: Int) {
        if showsMonth {
            month = calendar.date(byAdding: .month, value: count, to: month) ?? month
        } else if let date = CronaCalendarDate.adding(days: count * 7, to: day.selectedDate) {
            day.select(date)
        }
    }
}
