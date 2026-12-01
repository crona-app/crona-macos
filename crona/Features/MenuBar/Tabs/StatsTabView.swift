import AppKit
import SwiftUI

struct StatsTabView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var appState: CompanionAppState
    @ObservedObject private var alignment: DayAlignmentModel
    @ObservedObject private var statsService: PopoverStatsService
    @ObservedObject private var coreSettings: CoreSettingsService
    @ObservedObject private var dailyFocusService: DailyFocusService
    @ObservedObject private var systemGlass = SystemGlassSettings.shared

    init(appState: CompanionAppState) {
        self.appState = appState
        self.alignment = appState.dayAlignment
        self.coreSettings = appState.coreSettingsService
        self._statsService = ObservedObject(wrappedValue: appState.popoverStatsService)
        self._dailyFocusService = ObservedObject(wrappedValue: appState.dailyFocusService)
    }

    var body: some View {
        let snapshot = statsService.snapshot

        Group {
            if appState.isStatsCalendarPresented {
                statsCalendarContent(snapshot: snapshot)
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.96)),
                            removal: .opacity.combined(with: .scale(scale: 1.04))
                        ))
            } else {
                VStack(spacing: StatsLayout.sectionSpacing) {
                    PopoverDayHeader(appState: appState, libraryDestination: .review)
                    statsSummaryContent(snapshot: snapshot)
                }
            }
        }
        .animation(statsAnimation, value: appState.isStatsCalendarPresented)
    }

    private func statsSummaryContent(snapshot: PopoverStatsSnapshot) -> some View {
        ViewThatFits(in: .vertical) {
            statsSummaryBody(snapshot: snapshot)

            ScrollView(.vertical) {
                statsSummaryBody(snapshot: snapshot)
                    .padding(.vertical, 2)
            }
            .scrollIndicators(.hidden)
            .frame(maxHeight: 480)
        }
        .overlay(alignment: .topTrailing) {
            if snapshot.isLoading && snapshot.todayMetrics != nil {
                ProgressView()
                    .controlSize(.small)
                    .padding(6)
            }
        }
    }

    private func statsSummaryBody(snapshot: PopoverStatsSnapshot) -> some View {
        VStack(spacing: StatsLayout.sectionSpacing) {
            DailyStatsSummaryView(
                alignment: alignment.selectedDay.map { $0.date == snapshot.date } == false ? .loading : alignment.selectedState,
                metrics: snapshot.todayMetrics,
                highRiskCount: highRiskOutcome(statsDate: snapshot.date).first?.1,
                onRetry: { alignment.invalidate(settingsChanged: true) })
            FocusByTagSection(date: snapshot.date, tagFocus: appState.tagFocus, tagsModel: appState.tags)
            DailyActivityView(appState: appState)
            if let error = snapshot.lastErrorDescription, !error.isEmpty {
                Text(error).font(.caption).foregroundStyle(PopupVisualTheme.semantic(.error))
            }
        }
        .task(id: snapshot.date) {
            alignment.setActive(true)
            await alignment.select(date: snapshot.date)
        }
    }

    private func statsCalendarContent(snapshot: PopoverStatsSnapshot) -> some View {
        statsCalendarBody(snapshot: snapshot)
    }

    private func statsCalendarBody(snapshot: PopoverStatsSnapshot) -> some View {
        let anchoredSnapshot = snapshotForCalendar(snapshot)
        return VStack(alignment: .leading, spacing: StatsLayout.sectionSpacing) {
            calendarMonthGrid(
                snapshot: anchoredSnapshot,
                monthDate: statsService.calendarMonthDate ?? anchoredSnapshot.date
            )

            if let error = anchoredSnapshot.lastErrorDescription, !error.isEmpty {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(PopupVisualTheme.semantic(.error).opacity(0.9))
                    .padding(.horizontal, 4)
            }
        }
    }

    private var statsDivider: some View {
        Divider()
            .padding(.horizontal, 4)
            .overlay(PopupVisualTheme.divider.opacity(0.7))
    }

    private func calendarMonthGrid(snapshot: PopoverStatsSnapshot, monthDate: String) -> some View {
        let selectedDate = CronaCalendarDate.date(from: snapshot.date) ?? Date()
        let displayedMonthDate = CronaCalendarDate.date(from: monthDate) ?? selectedDate
        let monthTitle = calendarMonthTitle(for: displayedMonthDate)
        let days = calendarGridDays(containing: displayedMonthDate)
        let todayString =
            appState.daemonConnection.currentDate.isEmpty
            ? DailyFocusService.todayString()
            : appState.daemonConnection.currentDate
        let visibleDates = PopoverStatsService.monthRange(for: monthDate, through: todayString)

        return VStack(alignment: .leading, spacing: StatsLayout.gridSpacing) {
            HStack(spacing: 8) {
                CalendarRetryButton(alignment: alignment, stats: statsService, dates: visibleDates)
                Button {
                    appState.popoverStatsService.showPreviousCalendarMonth()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)

                Text(monthTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PopupVisualTheme.primaryText)
                    .lineLimit(1)

                Button {
                    appState.popoverStatsService.showNextCalendarMonth()
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .disabled(!appState.popoverStatsService.canShowNextCalendarMonth())
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .modifier(PopoverDatePillSurfaceModifier())
            .frame(height: 32)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7),
                spacing: 6
            ) {
                ForEach(calendarWeekdaySymbols(), id: \.self) { symbol in
                    Text(symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.5))
                        .frame(maxWidth: .infinity)
                }

                ForEach(Array(days.enumerated()), id: \.offset) { _, date in
                    calendarDayCell(
                        date: date,
                        selectedDate: snapshot.date,
                        displayedMonth: monthDate
                    )
                }
            }
        }
        .padding(StatsLayout.cardPadding)
        .background(subtleCardBackground(stroke: PopupVisualTheme.border, cornerRadius: 22))
        .task(id: visibleDates) {
            alignment.setActive(true)
            async let metrics: Void = statsService.prefetchCalendarDates(visibleDates)
            async let days: Void = alignment.setCalendarDates(visibleDates)
            _ = await (metrics, days)
        }
        .onDisappear { alignment.clearCalendarDates() }
    }

    private func snapshotForCalendar(_ snapshot: PopoverStatsSnapshot) -> PopoverStatsSnapshot {
        guard let anchor = statsService.calendarAnchorDate, anchor != snapshot.date else {
            return snapshot
        }
        return statsService.cachedSnapshot(for: anchor)
            ?? PopoverStatsSnapshot(date: anchor, isLoading: true)
    }

    private func calendarDayCell(
        date: Date?,
        selectedDate: String,
        displayedMonth: String
    ) -> some View {
        let calendar = calendarForLayout()
        let todayString =
            appState.daemonConnection.currentDate.isEmpty
            ? DailyFocusService.todayString()
            : appState.daemonConnection.currentDate
        let today = CronaCalendarDate.date(from: todayString) ?? Date()
        let dateString = date.map(calendarDateString(for:))
        let isInDisplayedMonth = dateString?.hasPrefix(String(displayedMonth.prefix(7))) == true
        let selected = isInDisplayedMonth && dateString == selectedDate
        let isToday = date.map { calendar.isDate($0, inSameDayAs: today) } ?? false
        let isFuture =
            date.map { calendar.compare($0, to: today, toGranularity: .day) == .orderedDescending }
            ?? false
        let cached = isInDisplayedMonth ? date.flatMap {
            appState.popoverStatsService.cachedSnapshot(for: calendarDateString(for: $0))
        } : nil
        let isAway = dateString.map {
            CalendarDayPresentation.isAway(date: $0, today: todayString, settings: coreSettings.settings)
        } ?? false
        let presentation = CalendarDayPresentation(metric: coreSettings.settings.calendarMetric,
            snapshot: cached, alignment: dateString.map { alignment.state(for: $0) } ?? .idle,
            isAway: isAway, isFuture: isFuture)
        let tileFill: AnyShapeStyle
        if isFuture {
            tileFill = AnyShapeStyle(PopupVisualTheme.primaryText.opacity(0.025))
        } else if presentation.isAway {
            tileFill = AnyShapeStyle(PopupVisualTheme.semantic(.success).opacity(0.12))
        } else if coreSettings.settings.calendarHeatmap, let intensity = presentation.intensity {
            tileFill = AnyShapeStyle(CalendarHeatmap.fill(intensity: intensity, metric: coreSettings.settings.calendarMetric, colorScheme: colorScheme))
        } else {
            tileFill = AnyShapeStyle(PopupVisualTheme.primaryText.opacity(0.05))
        }

        return Button {
            guard let date else { return }
            withAnimation(statsAnimation) {
                appState.popoverStatsService.selectDate(
                    calendarDateString(for: date),
                    isHistoricalAway: isAway
                )
                appState.day.select(calendarDateString(for: date))
                appState.isStatsCalendarPresented = false
                appState.popoverStatsService.endCalendar()
            }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 2) {
                    if let date {
                        Text("\(calendar.component(.day, from: date))")
                            .font(.caption2.weight(.bold).monospacedDigit())
                    }
                    Spacer(minLength: 0)
                }
                .foregroundStyle(
                    isAway
                        ? PopupVisualTheme.semantic(.success).opacity(0.9)
                        : selected
                            ? PopupVisualTheme.selectedControlText : PopupVisualTheme.primaryText
                )

                Spacer(minLength: 0)

                if date == nil || !isInDisplayedMonth || isFuture {
                    Color.clear.frame(height: 22)
                } else if presentation.isAway || coreSettings.settings.calendarMetric == .dayAlignment || presentation.intensity != nil {
                    CalendarMetricView(presentation: presentation).frame(maxWidth: .infinity)
                } else if cached == nil && !isFuture && date != nil {
                    ProgressView()
                        .controlSize(.mini)
                        .frame(maxWidth: .infinity)
                } else {
                    Text("—")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.45))
                        .frame(maxWidth: .infinity)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tileFill)
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(
                                isToday
                                    ? PopupVisualTheme.highlightedBorder
                                    : PopupVisualTheme.primaryText.opacity(isFuture ? 0.05 : 0.08),
                                lineWidth: systemGlass.increaseContrast ? 2 : (isToday ? 1.3 : 1)
                            )
                    }
            }
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PopupVisualTheme.selectedControlBackground.opacity(0.38))
                }
            }
            .opacity(isInDisplayedMonth ? (isFuture ? 0.35 : 1) : 0.28)
        }
        .buttonStyle(.plain)
        .disabled(date == nil || !isInDisplayedMonth || isFuture)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            date.map {
                CalendarDayAccessibility.label(
                    date: calendarDateString(for: $0),
                    isAway: presentation.isAway,
                    isToday: isToday,
                    isSelected: selected
                ) + (isAway ? "" : ", " + presentation.accessibilityValue)
            } ?? "Empty calendar day"
        )
        .accessibilityAddTraits(selected ? .isSelected : [])
    }


    private var statsAnimation: Animation? {
        systemGlass.reduceMotion ? nil : .easeInOut(duration: 0.18)
    }

    private func calendarGridDays(containing date: Date) -> [Date?] {
        let calendar = calendarForLayout()
        guard let monthInterval = calendar.dateInterval(of: .month, for: date),
            let dayRange = calendar.range(of: .day, in: .month, for: date)
        else {
            return []
        }

        let firstOfMonth = monthInterval.start
        let leading =
            (calendar.component(.weekday, from: firstOfMonth) - calendar.firstWeekday + 7) % 7
        var days: [Date?] = Array(repeating: nil, count: leading)

        for day in dayRange {
            days.append(calendar.date(bySetting: .day, value: day, of: firstOfMonth))
        }

        while days.count.isMultiple(of: 7) == false {
            days.append(nil)
        }

        return days
    }

    private func calendarWeekdaySymbols() -> [String] {
        let calendar = calendarForLayout()
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let offset = max(0, calendar.firstWeekday - 1)
        return Array(symbols[offset...] + symbols[..<offset])
    }

    private func calendarMonthTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendarForLayout()
        formatter.locale = Locale.current
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }

    private func calendarForLayout() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone.current
        return calendar
    }

    private func calendarDateString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendarForLayout()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    private func displayDate(_ date: String) -> String {
        formattedPopoverDate(date, appState: appState)
    }

    private func statsDateArrow(
        systemName: String,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(
                    isEnabled
                        ? PopupVisualTheme.primaryText
                        : PopupVisualTheme.primaryText.opacity(0.28)
                )
                .frame(width: 28, height: 28)
                .background {
                    Circle()
                        .fill(PopupVisualTheme.primaryText.opacity(isEnabled ? 0.06 : 0.02))
                }
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

extension StatsTabView {
    fileprivate func highRiskOutcome(statsDate: String) -> [(String, Int)] {
        CronaPenaltyPresentation.statsHighRiskCount(
            statsDate: statsDate, focus: dailyFocusService.snapshot
        ).map { [("High risk", $0)] } ?? []
    }
}

private struct CompactScoreRing: View {
    let score: Int

    var body: some View {
        ZStack {
            Circle()
                .stroke(PopupVisualTheme.primaryText.opacity(0.08), lineWidth: 9)

            Circle()
                .trim(from: 0, to: min(1, max(0, Double(score) / 100)))
                .stroke(
                    LinearGradient(
                        colors: [
                            PopupVisualTheme.primaryText.opacity(0.82), PopupVisualTheme.semantic(.focus).opacity(0.72),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 9, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            VStack(spacing: 0) {
                Text("\(score)")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("score")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.48))
            }
            .foregroundStyle(PopupVisualTheme.primaryText)
        }
        .animation(SystemGlassSettings.shared.reduceMotion ? nil : .easeOut(duration: 0.35), value: score)
    }
}
