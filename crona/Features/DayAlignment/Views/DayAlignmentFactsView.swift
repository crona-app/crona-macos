import SwiftUI

struct DayAlignmentFactsView: View {
    let state: DayAlignmentLoadState
    var onRetry: (() -> Void)?
    private var presentation: DayAlignmentPresentation { DayAlignmentPresentation(state: state) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("Day Alignment").font(.subheadline.weight(.semibold))
                Image(systemName: "info.circle").foregroundStyle(.secondary)
                    .help(DayAlignmentPresentation.historyHelp)
                Spacer(minLength: 0)
                if case .failed = state, let onRetry {
                    Button("Retry", action: onRetry).buttonStyle(.plain)
                }
            }
            HStack(alignment: .top, spacing: 8) {
                AlignmentGauge(title: "Alignment", value: presentation.scoreText, fraction: presentation.scoreFraction)
                AlignmentGauge(title: "Plan", value: presentation.planText, fraction: presentation.planFraction)
                AlignmentGauge(title: "Rhythm", value: presentation.rhythmText, fraction: presentation.rhythmFraction)
            }
            if !presentation.message.isEmpty {
                Text(presentation.message).font(.caption2).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct AlignmentGauge: View {
    let title: String
    let value: String
    let fraction: Double?

    private var tint: Color {
        guard let fraction else { return .secondary }
        return PopupVisualTheme.semantic(fraction >= 0.75 ? .success : (fraction >= 0.45 ? .warning : .error))
    }
    var body: some View {
        VStack(spacing: 5) {
            ZStack(alignment: .top) {
                Circle().trim(from: 0.5, to: 1)
                    .stroke(.secondary.opacity(0.16), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 64, height: 64).padding(3)
                if let fraction {
                    Circle().trim(from: 0.5, to: 0.5 + min(1, max(0, fraction)) / 2)
                        .stroke(tint, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 64, height: 64).padding(3)
                }
                Text(value).font(.system(size: 15, weight: .semibold, design: .rounded)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .frame(width: 66, height: 42, alignment: .bottom)
            }.frame(width: 70, height: 42, alignment: .top).clipped()
            Text(title).font(.caption.weight(.semibold))
        }.frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title).accessibilityValue(value.isEmpty ? "Not assessed" : value)
    }
}
