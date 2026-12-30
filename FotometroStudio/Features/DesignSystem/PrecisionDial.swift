import SwiftUI

/// Horizontal tactile Liquid Glass precision dial with haptic detents over tick marks.
struct PrecisionDial: View {
    let title: String
    let valueLabel: String
    var accent: Color = MeterTheme.studioOrange
    @Binding var normalizedValue: Double // 0.0 ... 1.0
    var stepCount: Int = 36
    var isDisabled: Bool = false
    var subtitle: String? = nil

    @State private var dragStartValue: Double?
    @State private var lastTickIndex: Int = -1

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title.uppercased())
                    .font(.system(size: 10.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(MeterTheme.textSecondary)

                Text(valueLabel)
                    .monoNumeric(18, weight: .bold)
                    .foregroundStyle(isDisabled ? MeterTheme.textMuted : MeterTheme.textPrimary)

                Spacer()

                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(MeterTheme.textMuted)
                }
            }

            GeometryReader { geo in
                let width = max(geo.size.width, 1)
                ZStack {
                    TickRuler(value: normalizedValue, stepCount: stepCount, accent: accent)

                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(isDisabled ? MeterTheme.textMuted : accent)
                        .frame(width: 2.5, height: 30)
                        .shadow(color: isDisabled ? .clear : accent.opacity(0.75), radius: 6)
                }
                .contentShape(Rectangle())
                .highPriorityGesture(
                    DragGesture(minimumDistance: 2)
                        .onChanged { gesture in
                            guard !isDisabled else { return }
                            if dragStartValue == nil {
                                dragStartValue = normalizedValue
                                HapticsManager.prepare()
                            }
                            let start = dragStartValue ?? normalizedValue
                            let delta = -Double(gesture.translation.width) / Double(width * 0.85)
                            let next = min(max(start + delta, 0.0), 1.0)
                            normalizedValue = next

                            let tick = Int((next * Double(stepCount)).rounded())
                            if tick != lastTickIndex {
                                lastTickIndex = tick
                                HapticsManager.tick()
                            }
                        }
                        .onEnded { _ in
                            dragStartValue = nil
                        }
                )
            }
            .frame(height: 36)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 11)
        .studioCard(cornerRadius: 20, tintOpacity: 0.42)
    }
}

private struct TickRuler: View {
    let value: Double
    let stepCount: Int
    let accent: Color

    var body: some View {
        Canvas { context, size in
            let center = size.width / 2
            let span = size.width * 0.85

            for i in 0...stepCount {
                let frac = Double(i) / Double(stepCount)
                let x = center + (frac - value) * span
                guard x >= 4 && x <= size.width - 4 else { continue }

                let isMajor = i % 3 == 0
                let tickH: CGFloat = isMajor ? 20 : 11
                let distNorm = abs(x - center) / (size.width * 0.5)
                let alpha = max(1.0 - distNorm * 0.80, 0.14)

                var path = Path()
                let yTop = (size.height - tickH) / 2
                path.move(to: CGPoint(x: x, y: yTop))
                path.addLine(to: CGPoint(x: x, y: yTop + tickH))

                let color = abs(x - center) < 3.5 ? accent : Color.white.opacity(isMajor ? alpha * 0.90 : alpha * 0.48)
                context.stroke(path, with: .color(color), lineWidth: isMajor ? 1.55 : 1.0)
            }
        }
    }
}
