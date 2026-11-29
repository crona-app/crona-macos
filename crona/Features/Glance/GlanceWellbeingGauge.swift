import SwiftUI

struct GlanceWellbeingGauge: View {
    let metric: GlanceWellbeingMetric

    private var tint: Color {
        guard metric.fraction != nil else { return .secondary }
        switch metric.id {
        case .mood: return PopupVisualTheme.semantic(.mood)
        case .energy: return PopupVisualTheme.semantic(.energy)
        case .sleep: return PopupVisualTheme.semantic(.info)
        case .screen:
            return PopupVisualTheme.semantic(metric.value.hasPrefix("+") ? .error : .success)
        }
    }

    var body: some View {
        VStack(spacing: 5) {
            ZStack(alignment: .top) {
                Circle().trim(from: 0.5, to: 1)
                    .stroke(.secondary.opacity(0.16), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 64, height: 64).padding(3)
                if let fraction = metric.fraction {
                    Circle().trim(from: 0.5, to: 0.5 + fraction / 2)
                        .stroke(tint, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 64, height: 64).padding(3)
                }
                Text(metric.value)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                    .frame(width: 66, height: 42, alignment: .bottom)
            }
            .frame(width: 70, height: 42, alignment: .top).clipped()
            Text(metric.title).font(.caption.weight(.semibold))
            Text(metric.comparison)
                .font(.system(size: 10)).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metric.title)
        .accessibilityValue("\(metric.value == "—" ? "Not recorded" : metric.value), \(metric.comparison)")
    }
}
