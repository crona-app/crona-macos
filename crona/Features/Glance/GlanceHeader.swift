import SwiftUI

struct GlanceHeader: View {
    @ObservedObject var state: CompanionAppState
    @ObservedObject var model: GlanceModel
    @ObservedObject private var day: PopoverDayModel
    @ObservedObject private var coreSettings: CoreSettingsService

    init(state: CompanionAppState, model: GlanceModel) {
        self.state = state
        self.model = model
        day = model.day
        coreSettings = state.coreSettingsService
    }

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(nsImage: CronaAppIcon.image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .accessibilityHidden(true)
                Text("Glance")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(PopupVisualTheme.primaryText)
            }
            Spacer(minLength: 12)
            actions
        }
        .frame(minHeight: 40)
        .overlay {
            if !state.hasActiveFocusSession {
                PopoverDayHeader(appState: state, day: day)
                    .frame(width: 280)
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            if !model.isSelectedDayAway {
                Menu {
                    Button { state.issueCreator.presentCreator() } label: {
                        Label("Create Issue (I)", systemImage: "plus")
                    }
                    Button { model.toggleCapture() } label: {
                        Label("Bulk Add Issues (B)", systemImage: "text.badge.plus")
                    }
                } label: {
                    Label("Add Issue", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(PopupVisualTheme.primaryText)
                        .padding(.horizontal, 14)
                        .frame(height: 32)
                        .background(glassCapsuleBackground(emphasis: 0.08))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .disabled(!day.isToday || state.hasActiveFocusSession)
                .help("Create an issue (I) or bulk add issues (B)")

                if day.isToday && !state.hasActiveFocusSession {
                    Button {
                        Task { await model.setAwayMode(true) }
                    } label: {
                        Image(systemName: "figure.walk")
                    }
                    .buttonStyle(GlanceButtonStyle())
                    .disabled(!model.canChangeAwayMode || coreSettings.isSaving)
                    .help("Mark Today as Away")
                    .accessibilityLabel("Mark Today as Away")

                    Button { model.prepare() } label: {
                        Image(systemName: "timer")
                    }
                    .buttonStyle(GlanceButtonStyle(prominent: true))
                    .help("Quick Session (S)")
                    .accessibilityLabel("Quick Session")
                }
            }
            Button { model.showsCustomization = true } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(GlanceButtonStyle())
            .help("Customize Glance")
            .accessibilityLabel("Customize Glance")

            Button { model.dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 12, weight: .semibold))
                    .frame(width: 32, height: 32).background(glassCapsuleBackground(emphasis: 0.08))
            }
            .buttonStyle(GlassPressButtonStyle())
            .help("Close Glance")
            .accessibilityLabel("Close Glance")
        }
    }
}
