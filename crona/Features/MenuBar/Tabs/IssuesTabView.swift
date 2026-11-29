import AppKit
import SwiftUI

struct IssuesTabView: View {
    @ObservedObject var appState: CompanionAppState
    let displayClock: PopupDisplayClock

    var body: some View {
        switch appState.daemonConnection.connectionState {
        case .connected:
            if appState.timerService.snapshot.sessionID != nil,
                appState.timerService.snapshot.state != "idle",
                appState.timerService.snapshot.state != "disconnected"
            {
                fitOrScroll {
                    ActiveTimerView(
                        appState: appState,
                        displayClock: displayClock
                    )
                }
            } else if appState.todayIsAway {
                AwayModeView(appState: appState)
            } else if appState.selectedFocusIssue != nil || appState.isAdhocStartSelected {
                fitOrScroll {
                    FocusStartConfigView(appState: appState, issue: appState.selectedFocusIssue)
                }
            } else {
                // Scrolls only its issue list, so the day pill and section switch stay put.
                IdleFocusView(appState: appState)
            }
        case .connecting, .disconnected, .idle:
            fitOrScroll {
                PlaceholderPanel(
                    icon: "bolt.horizontal.circle",
                    title: "Connecting to Crona",
                    subtitle: "The companion is waiting for the daemon to become available."
                )
            }
        case .incompatible, .error:
            fitOrScroll {
                VStack(spacing: 12) {
                    PlaceholderPanel(
                        icon: "exclamationmark.triangle.fill",
                        title: "Connection Error",
                        subtitle: appState.daemonConnection.lastErrorDescription
                            ?? "Unable to reach Crona."
                    )
                    if appState.daemonConnection.connectionState == .incompatible {
                        Link(destination: CronaConnectionFailure.updateURL) {
                            Label("Update Crona", systemImage: "arrow.up.circle")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }
            }
        }
    }

    private func fitOrScroll<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ViewThatFits(in: .vertical) {
            content()

            ScrollView(.vertical) {
                content()
                    .padding(.vertical, 2)
            }
            .scrollIndicators(.hidden)
            .frame(maxHeight: 480)
        }
    }
}

struct AwayModeView: View {
    @ObservedObject var appState: CompanionAppState

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "figure.walk.circle.fill")
                .font(.system(size: 42, weight: .semibold))
                .foregroundStyle(PopupVisualTheme.semantic(.away).opacity(0.82))

            Text("Away Mode")
                .font(.title3.weight(.bold))
                .foregroundStyle(PopupVisualTheme.primaryText)

            Text("You chose to rest and recover today.")
                .font(.subheadline)
                .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.68))
                .multilineTextAlignment(.center)

            if appState.coreSettingsService.settings.awayModeEnabled {
                Button {
                    appState.setAwayMode(false)
                } label: {
                    if appState.coreSettingsService.isSaving {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Label("Disable Away", systemImage: "sun.max.fill")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(appState.coreSettingsService.isSaving)
            } else {
                Text("Today is protected by a configured rest rule.")
                    .font(.caption)
                    .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.52))
            }

            if let error = appState.coreSettingsService.lastErrorDescription, !error.isEmpty {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(PopupVisualTheme.semantic(.error).opacity(0.9))
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .padding(.horizontal, 20)
        .background(cardBackground(stroke: PopupVisualTheme.border, cornerRadius: 24))
    }
}

struct ActiveTimerView: View {
    @ObservedObject var appState: CompanionAppState
    @ObservedObject var displayClock: PopupDisplayClock
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let now = displayClock.now
        let presentation = TimerPresentation.from(
            appState.timerService.snapshot,
            at: now
        )

        VStack(spacing: 16) {
            VStack(spacing: 10) {
                Image(systemName: presentation.phaseSymbolName)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.58))

                Text(presentation.phaseTitle)
                    .font(.headline)
                    .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.68))

                Text(timeText(for: presentation))
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: presentation.mode != .stopwatch))
                    .animation(
                        reduceMotion ? nil : .snappy(duration: 0.22),
                        value: presentation.displaySeconds
                    )
                    .foregroundStyle(PopupVisualTheme.primaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 4)

            if let progress = presentation.progressFraction {
                ReverseProgressBar(progress: progress)
                    .frame(height: 6)
                    .padding(.horizontal, 8)
            }

            if let endDate = TimerEndProjection.activeEndDate(
                snapshot: appState.timerService.snapshot,
                now: now
            ) {
                EndsAtRow(date: endDate)
            }

            if appState.timerService.snapshot.adhoc {
                Text("Quick Session").font(.headline)
            } else if hasContext {
                VStack(alignment: .center, spacing: 10) {
                    if let issue = appState.contextService.snapshot.issueTitle {
                        Label {
                            Text(issue)
                                .font(.headline)
                                .foregroundStyle(PopupVisualTheme.primaryText)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                        } icon: {
                            Image(systemName: "record.circle.fill")
                                .foregroundStyle(PopupVisualTheme.semantic(.focus))
                        }
                    }

                    HStack(spacing: 14) {
                        if let repo = appState.contextService.snapshot.repoName {
                            compactMetaChip(icon: "folder.fill", text: repo)
                        }
                        if let stream = appState.contextService.snapshot.streamName {
                            compactMetaChip(icon: "arrow.triangle.branch", text: stream)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .padding(.horizontal, 18)
                .background(cardBackground(stroke: PopupVisualTheme.border))
            }

            HStack(spacing: 10) {
                if presentation.canAdvance, let title = presentation.advanceTitle {
                    actionPill(
                        title,
                        fill: PopupVisualTheme.primaryText.opacity(0.18),
                        shortcut: nil,
                        shortcutLabel: nil,
                        action: appState.advanceTimer
                    )
                }
                if presentation.canPause {
                    actionPill(
                        "Pause",
                        fill: PopupVisualTheme.primaryText.opacity(0.18),
                        shortcut: KeyboardShortcut("p", modifiers: []),
                        shortcutLabel: "P"
                    ) {
                        appState.pauseTimer()
                    }
                }
                if presentation.canResume {
                    actionPill(
                        "Resume",
                        fill: PopupVisualTheme.primaryText.opacity(0.18),
                        shortcut: KeyboardShortcut("r", modifiers: []),
                        shortcutLabel: "R"
                    ) {
                        appState.resumeTimer()
                    }
                }
                if presentation.canEnd {
                    actionPill(
                        "End",
                        fill: PopupVisualTheme.primaryText.opacity(0.08),
                        shortcut: KeyboardShortcut("e", modifiers: []),
                        shortcutLabel: "E"
                    ) {
                        appState.endTimer()
                    }
                }
            }

            if let upcoming = presentation.upcomingSegment {
                MetricStripCard(
                    icon: upcoming.kind == .work ? "bolt.fill" : "cup.and.saucer.fill",
                    tint: upcoming.kind == .work
                        ? PopupVisualTheme.semantic(.focus) : PopupVisualTheme.semantic(.breakTime),
                    title: upcoming.title,
                    value: shortDuration(upcoming.durationSeconds)
                )
            }
        }
    }

    private var hasContext: Bool {
        appState.contextService.snapshot.issueTitle != nil
            || appState.contextService.snapshot.repoName != nil
            || appState.contextService.snapshot.streamName != nil
    }

    private func compactMetaChip(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(text)
                .lineLimit(1)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.72))
    }

    private func timeText(for presentation: TimerPresentation) -> String {
        MenuBarTextFormatter.formatClock(seconds: presentation.displaySeconds)
    }

    private func shortDuration(_ seconds: Int) -> String {
        MenuBarTextFormatter.formatCompactDuration(seconds: seconds)
    }

}

struct IdleFocusView: View {
    @ObservedObject var appState: CompanionAppState
    @ObservedObject private var issueActionsService: IssueActionsService

    @ObservedObject private var dailyIssues: DailyIssuesModel

    init(appState: CompanionAppState) {
        self.appState = appState
        self.issueActionsService = appState.issueActionsService
        self.dailyIssues = appState.dailyIssues
    }

    /// Room left for the issue list once the pinned header and footer are laid out.
    private static let listMaxHeight: CGFloat = 340

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            PopoverDayHeader(appState: appState)

            if appState.coreSettingsService.isSaving {
                ProgressView().controlSize(.small)
            }

            if let error = appState.coreSettingsService.lastErrorDescription, !error.isEmpty {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(PopupVisualTheme.semantic(.error).opacity(0.9))
            }

            HStack(spacing: 6) {
                DailySectionPicker(dailyIssues: dailyIssues)
                TagFilterMenu(pane: .issues, tagsModel: appState.tags)
            }

            ViewThatFits(in: .vertical) {
                issueList
                ScrollView(.vertical) {
                    issueList.padding(.vertical, 2)
                }
                .scrollIndicators(.hidden)
                .frame(maxHeight: Self.listMaxHeight)
            }

            CarryUndoToast(carryOver: appState.carryOver)

            HStack(spacing: 8) {
                Button(action: appState.beginAdhocStart) {
                    HStack(spacing: 10) {
                        Image(systemName: "timer").foregroundStyle(
                            PopupVisualTheme.semantic(.focus))
                        Text("Quick Session").font(.subheadline.weight(.semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(PopupVisualTheme.tertiaryText)
                    }
                    .foregroundStyle(PopupVisualTheme.primaryText)
                    .padding(14)
                    .background(
                        subtleCardBackground(stroke: PopupVisualTheme.border, cornerRadius: 16)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(GlassPressButtonStyle())

                Button(action: appState.issueCapture.present) {
                    Image(systemName: "text.badge.plus")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(PopupVisualTheme.primaryText)
                        .frame(width: 48)
                        .frame(maxHeight: .infinity)
                        .background(
                            subtleCardBackground(stroke: PopupVisualTheme.border, cornerRadius: 16)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(GlassPressButtonStyle())
                .help("Bulk Add Issues")
                .accessibilityLabel("Bulk Add Issues")
            }
            .fixedSize(horizontal: false, vertical: true)

            if let error = issueActionsService.lastErrorMessage {
                HStack(spacing: 7) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(PopupVisualTheme.semantic(.warning))
                    Text(error)
                        .lineLimit(2)
                    Spacer(minLength: 0)
                    Button {
                        issueActionsService.clearError()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .buttonStyle(.plain)
                    .menuBarIconHitTarget()
                }
                .font(.caption)
                .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.72))
                .padding(.horizontal, 4)
            }
        }
    }

    @ViewBuilder
    private var issueList: some View {
        let sectionIssues = dailyIssues.sections.issues(in: dailyIssues.section)
        if let error = dailyIssues.errorMessage {
            VStack(spacing: 8) {
                Text(error).font(.caption).foregroundStyle(.secondary)
                Button("Retry") { Task { await dailyIssues.refresh() } }
            }
        } else if dailyIssues.isLoading && dailyIssues.loadedDate == nil {
            ProgressView("Loading issues")
        } else if sectionIssues.isEmpty {
            PlaceholderPanel(
                icon: "checkmark.circle",
                title: DailySectionPicker.emptyText(for: dailyIssues.section),
                subtitle: DailySectionPicker.emptyHint(for: dailyIssues.section)
            )
        } else {
            VStack(spacing: 12) {
                let isToday = appState.day.isToday
                let inboxIDs = Set(dailyIssues.sections.inbox.map(\.id))
                ForEach(sectionIssues) { issue in
                    FocusIssueRow(
                        appState: appState, issue: issue,
                        carryAction: CronaCarryPresentation.menuAction(
                            for: issue, isToday: isToday, section: dailyIssues.section),
                        isInbox: inboxIDs.contains(issue.id)
                    ) {
                        appState.selectFocusIssue(issue)
                    }
                }
            }
        }
    }
}

struct FocusIssueRow: View {
    @ObservedObject var appState: CompanionAppState
    @ObservedObject private var issueActionsService: IssueActionsService
    let issue: DailyFocusIssue
    let onStart: () -> Void
    let onDetails: (() -> Void)?
    let beforeAction: (() -> Void)?
    let actionsEnabled: Bool
    @State private var isActionsHovered = false

    let carryAction: CronaCarryAction?
    /// Inbox rows can be moved into a regular stream.
    let isInbox: Bool

    init(
        appState: CompanionAppState, issue: DailyFocusIssue, carryAction: CronaCarryAction? = nil,
        isInbox: Bool = false, onDetails: (() -> Void)? = nil, beforeAction: (() -> Void)? = nil,
        actionsEnabled: Bool = true, onStart: @escaping () -> Void
    ) {
        self.appState = appState
        self.issue = issue
        self.carryAction = carryAction
        self.isInbox = isInbox
        self.onStart = onStart
        self.onDetails = onDetails
        self.beforeAction = beforeAction
        self.actionsEnabled = actionsEnabled
        self.issueActionsService = appState.issueActionsService
    }

    private var editTagsButton: some View {
        Button {
            beforeAction?()
            appState.tagEditor.present(.issue(id: issue.id, title: issue.title), tags: issue.tags)
        } label: {
            Label("Edit Tags…", systemImage: TagPresentation.icon)
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(issue.title)
                        .font(.headline)
                        .foregroundStyle(PopupVisualTheme.primaryText)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .help(issue.title)
                    TagChipsView(tags: issue.tags, tagsModel: appState.tags)
                }
                .onTapGesture {
                    if let onDetails { onDetails() } else { appState.openIssueDetails(issue) }
                }

                HStack(spacing: 12) {
                    if issue.carriedAway {
                        metaLabel(
                            icon: CronaCarryPresentation.carriedIcon,
                            text: CronaCarryPresentation.carriedChipText,
                            color: CronaCarryPresentation.carriedColor)
                    } else {
                        metaLabel(
                            icon: CronaIssueStatusPresentation.icon(for: issue.status),
                            text: CronaIssueStatusPresentation.status(for: issue.status)?.title
                                ?? issue.status.replacingOccurrences(of: "_", with: " ").capitalized,
                            color: CronaIssueStatusPresentation.color(for: issue.status))
                    }
                    metaLabel(icon: "clock.fill", text: metaLine)
                    if issue.pinnedDaily == true {
                        metaLabel(icon: "pin.fill", text: "Pinned")
                    }
                    CarryBadge(carry: issue.carry) { formattedPopoverDate($0, appState: appState) }
                    PenaltyRiskMarker(penalty: issue.penalty)
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)

            Spacer()

            Menu {
                Button {
                    if let onDetails { onDetails() } else { appState.openIssueDetails(issue) }
                } label: {
                    Label("View Details", systemImage: "info.circle")
                }
                Button {
                    beforeAction?()
                    appState.issueCreator.presentEditor(for: issue)
                } label: {
                    Label("Edit Issue", systemImage: "pencil")
                }
                editTagsButton

                Button(role: .destructive) {
                    beforeAction?()
                    appState.issueActions.presentDelete(for: issue)
                } label: {
                    Label("Delete Issue", systemImage: "trash")
                }

                Divider()
                Button {
                    beforeAction?()
                    appState.issueActions.presentManualSession(for: issue)
                } label: {
                    Label("Log Session…", systemImage: "clock.fill")
                }

                Divider()
                if isInbox {
                    moveMenu
                }
                statusMenu
                dueDateMenu
                carryMenuItem
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(
                        PopupVisualTheme.primaryText.opacity(isActionsHovered ? 0.9 : 0.62)
                    )
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(PopupVisualTheme.primaryText.opacity(isActionsHovered ? 0.1 : 0))
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .onHover { isActionsHovered = $0 }
                    .animation(
                        SystemGlassSettings.shared.reduceMotion ? nil : .easeOut(duration: 0.12),
                        value: isActionsHovered
                    )
                    .menuBarIconHitTarget()
            }
            .disabled(!actionsEnabled)
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Issue actions")

            if isWorking {
                ProgressView()
                    .controlSize(.small)
            } else {
                Button(action: onStart) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(PopupVisualTheme.primaryText.opacity(0.82))
                        .frame(width: 28, height: 28)
                        .contentShape(Circle())
                        .background(glassCapsuleBackground(emphasis: 0.08))
                }
                .disabled(!actionsEnabled)
                .buttonStyle(GlassPressButtonStyle())
                .help("Start focus")
                .accessibilityLabel("Start focus")
            }
        }
        .padding(16)
        .background(subtleCardBackground(stroke: PopupVisualTheme.border, cornerRadius: 18))
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .onTapGesture { onDetails?() }
        .contextMenu {
            if actionsEnabled {
                Button {
                    beforeAction?()
                    appState.issueCreator.presentEditor(for: issue)
                } label: {
                    Label("Edit Issue", systemImage: "pencil")
                }
                editTagsButton
                Button(role: .destructive) {
                    beforeAction?()
                    appState.issueActions.presentDelete(for: issue)
                } label: {
                    Label("Delete Issue", systemImage: "trash")
                }
                Divider()
                Button {
                    beforeAction?()
                    appState.issueActions.presentManualSession(for: issue)
                } label: {
                    Label("Log Session…", systemImage: "clock.fill")
                }
                Divider()
                statusMenu
                dueDateMenu
            } else {
                Button {
                    if let onDetails { onDetails() } else { appState.openIssueDetails(issue) }
                } label: {
                    Label("View Details", systemImage: "info.circle")
                }
            }
        }
        .disabled(isWorking)
    }

    @ViewBuilder
    private var statusMenu: some View {
        Menu {
            if let transitions = issueActionsService.transitionsByIssueID[issue.id] {
                if let blockedReason = transitions.blockedReason {
                    Text(blockedReason)
                } else if transitions.allowedStatuses.isEmpty {
                    Text("No available transitions")
                } else {
                    ForEach(transitions.allowedStatuses) { status in
                        Button {
                            beforeAction?()
                            appState.issueActions.requestStatusChange(issue: issue, status: status)
                        } label: {
                            Label(status.title, systemImage: status.systemImage)
                        }
                    }
                }
            } else {
                Text("Loading statuses…")
            }
        } label: {
            Label("Change Status", systemImage: "arrow.triangle.branch")
        }
    }

    @ViewBuilder
    private var dueDateMenu: some View {
        Menu {
            Button {
                beforeAction?()
                appState.issueActions.setDueDate(issue, date: anchorDate)
            } label: {
                Label("Today", systemImage: "calendar")
            }

            if let tomorrow = CronaCalendarDate.adding(days: 1, to: anchorDate) {
                Button {
                    beforeAction?()
                    appState.issueActions.setDueDate(issue, date: tomorrow)
                } label: {
                    Label("Tomorrow", systemImage: "sunrise")
                }
            }

            if let nextWeek = CronaCalendarDate.adding(days: 7, to: anchorDate) {
                Button {
                    beforeAction?()
                    appState.issueActions.setDueDate(issue, date: nextWeek)
                } label: {
                    Label("Next Week", systemImage: "calendar.badge.plus")
                }
            }

            Divider()

            Button {
                beforeAction?()
                appState.issueActions.presentCustomDueDate(for: issue)
            } label: {
                Label("Choose Date…", systemImage: "calendar.circle")
            }

            if issue.todoForDate != nil {
                Button(role: .destructive) {
                    beforeAction?()
                    appState.issueActions.clearDueDate(issue)
                } label: {
                    Label("Clear Due Date", systemImage: "calendar.badge.minus")
                }
            }
        } label: {
            Label("Due Date", systemImage: "calendar")
        }
    }

    private var anchorDate: String {
        let value = appState.dailyFocusService.snapshot.date
        if !value.isEmpty { return value }
        return appState.daemonConnection.currentDate.isEmpty
            ? DailyFocusService.todayString()
            : appState.daemonConnection.currentDate
    }

    private var isWorking: Bool {
        issueActionsService.actionInFlightIssueID == issue.id
    }

    private var moveMenu: some View {
        Menu {
            ForEach(appState.issueCreationService.destinations) { destination in
                Button(destination.label) {
                    Task {
                        if await issueActionsService.moveIssue(issue, to: destination) {
                            await appState.dailyIssues.refresh()
                        }
                    }
                }
            }
        } label: {
            Label("Move to", systemImage: "tray.and.arrow.up")
        }
        .disabled(appState.issueCreationService.destinations.isEmpty)
    }

    @ViewBuilder
    private var carryMenuItem: some View {
        switch carryAction {
        case .undo?:
            Button {
                Task { await appState.carryOver.undoCarry(issueID: issue.id) }
            } label: {
                Label("Undo Carry", systemImage: "arrow.uturn.backward")
            }
            .disabled(appState.carryOver.inFlightIssueID != nil)
        case .carry?:
            Button {
                Task { await appState.carryOver.carry(issue) }
            } label: {
                Label("Carry to Tomorrow", systemImage: CronaCarryPresentation.carriedIcon)
            }
            .disabled(appState.carryOver.inFlightIssueID != nil)
        case nil:
            EmptyView()
        }
    }

    private var metaLine: String {
        let worked = MenuBarTextFormatter.formatCompactDuration(seconds: issue.workedSeconds)
        if let estimate = issue.estimateMinutes, estimate > 0 {
            return "\(worked) / \(MenuBarTextFormatter.formatMinutes(estimate))"
        }
        return worked
    }

    private func metaLabel(icon: String, text: String, color: Color? = nil) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(text)
                .lineLimit(1)
        }
        .font(.caption)
        .foregroundStyle(color ?? PopupVisualTheme.primaryText.opacity(0.62))
    }
}
