import SwiftUI

struct CalendarMetricView: View {
    let presentation: CalendarDayPresentation

    var body: some View {
        Group {
            if presentation.isFuture {
                Color.clear.frame(height: 22)
            } else if presentation.isAway {
                HStack(spacing: 2) {
                    Image(systemName: "figure.walk").font(.system(size: 8, weight: .semibold))
                    Text("Away").font(.system(size: 9, weight: .semibold))
                }
                .foregroundStyle(PopupVisualTheme.semantic(.success))
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 22)
            } else if presentation.metric == .dayAlignment {
                ZStack {
                    Circle().stroke(.secondary.opacity(0.15), lineWidth: 3)
                    if let fraction = presentation.intensity {
                        Circle().trim(from: 0, to: fraction)
                            .stroke(PopupVisualTheme.semantic(fraction >= 0.75 ? .success : (fraction >= 0.45 ? .warning : .error)),
                                style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    Text(presentation.value).font(.system(size: 8, weight: .semibold)).monospacedDigit()
                }.frame(width: 22, height: 22)
            } else {
                Text(presentation.value)
                    .font(.system(size: 10, weight: .semibold)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 22)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.accessibilityValue)
        .help(presentation.accessibilityValue)
    }
}

struct CalendarHeatmap: View {
    @Environment(\.colorScheme) private var colorScheme
    let intensity: Double?
    let enabled: Bool
    let metric: CalendarMetric

    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(enabled ? Self.fill(intensity: intensity, metric: metric, colorScheme: colorScheme) : .clear)
    }

    static func fill(intensity: Double?, metric: CalendarMetric, colorScheme: ColorScheme) -> Color {
        guard let intensity else { return .clear }
        if metric == .workedTime {
            let opacity = intensity > 0 ? (colorScheme == .dark ? 0.90 : 0.42) : 0.12
            return CalendarHeatmapColor.workedTime(intensity: intensity).color.opacity(opacity)
        }
        return PopupVisualTheme.semantic(intensity >= 0.75 ? .success : (intensity >= 0.45 ? .warning : .error))
            .opacity(0.24)
    }
}
