import SwiftUI

/// Ultra-slim analog EV deviation needle (-4 ... 0 ... +4 EV) for Liquid Glass HUD.
struct EVScaleBar: View {
    let deltaEV: Double
    var showZones: Bool = false
    var label: String? = nil

    private let maxRange: Double = 4.0

    var body: some View {
        VStack(spacing: 3) {
            HStack {
                Text(label ?? "EV")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(MeterTheme.textMuted)
                Spacer()
                Text(statusText)
                    .monoNumeric(10.5, weight: .bold)
                    .foregroundStyle(needleColor)
            }

            GeometryReader { geo in
                let width = max(geo.size.width, 1)
                let clamped = min(max(deltaEV, -maxRange), maxRange)
                let norm = (clamped + maxRange) / (2 * maxRange)
                let indicatorX = norm * width

                ZStack(alignment: .leading) {
                    Canvas { context, size in
                        let totalTicks = 24
                        for i in 0...totalTicks {
                            let x = (Double(i) / Double(totalTicks)) * size.width
                            let isCenter = i == totalTicks / 2
                            let isFullStop = i % 3 == 0
                            let h: CGFloat = isCenter ? 14 : (isFullStop ? 9 : 4.5)
                            var path = Path()
                            let y0 = (size.height - h) / 2
                            path.move(to: CGPoint(x: x, y: y0))
                            path.addLine(to: CGPoint(x: x, y: y0 + h))
                            let color = isCenter
                                ? Color.white
                                : Color.white.opacity(isFullStop ? 0.55 : 0.24)
                            context.stroke(path, with: .color(color), lineWidth: isCenter ? 1.6 : 0.9)
                        }
                    }

                    let centerX = width / 2
                    let barLeft = min(centerX, indicatorX)
                    let barWidth = max(abs(indicatorX - centerX), 0)
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(needleColor.opacity(0.75))
                        .frame(width: barWidth, height: 2.5)
                        .offset(x: barLeft)

                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(needleColor)
                        .frame(width: 3.5, height: 17)
                        .shadow(color: needleColor.opacity(0.85), radius: 5)
                        .offset(x: max(min(indicatorX - 1.75, width - 3.5), 0))
                }
            }
            .frame(height: 17)

            if showZones {
                HStack {
                    Text("-4")
                    Spacer()
                    Text("-2")
                    Spacer()
                    Text("0 · V")
                        .foregroundStyle(MeterTheme.textSecondary)
                    Spacer()
                    Text("+2")
                    Spacer()
                    Text("+4")
                }
                .monoNumeric(8.5, weight: .medium)
                .foregroundStyle(MeterTheme.textMuted)
            }
        }
    }

    private var needleColor: Color {
        let absVal = abs(deltaEV)
        if absVal < 0.25 { return MeterTheme.safeGreen }
        if absVal < 1.2 { return MeterTheme.studioAmber }
        if deltaEV < 0 { return MeterTheme.liquidIce }
        return MeterTheme.alertRed
    }

    private var statusText: String {
        let absVal = abs(deltaEV)
        if absVal < 0.15 { return "0.0 EV · ÓPTIMO" }
        let dir = deltaEV > 0 ? "SOBRE" : "SUB"
        return "\(Formatters.signedEV(deltaEV)) EV · \(dir)"
    }
}
