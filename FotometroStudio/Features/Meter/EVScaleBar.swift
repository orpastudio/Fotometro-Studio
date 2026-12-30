import SwiftUI

/// Classic analog EV deviation needle (-4 ... 0 ... +4 EV) + Ansel Adams Zone System readout.
struct EVScaleBar: View {
    let deltaEV: Double
    var showZones: Bool = true
    var label: String? = nil

    private let maxRange: Double = 4.0

    var body: some View {
        VStack(spacing: 5) {
            HStack {
                Text(label ?? "EXPOSICIÓN VS EV MEDIDO")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(MeterTheme.textMuted)
                Spacer()
                Text(statusText)
                    .monoNumeric(11.5, weight: .bold)
                    .foregroundStyle(needleColor)
            }

            GeometryReader { geo in
                let width = max(geo.size.width, 1)
                let clamped = min(max(deltaEV, -maxRange), maxRange)
                let norm = (clamped + maxRange) / (2 * maxRange)
                let indicatorX = norm * width

                ZStack(alignment: .leading) {
                    // Track ticks (-4 to +4 in 1/3 stop increments)
                    Canvas { context, size in
                        let totalTicks = 24
                        for i in 0...totalTicks {
                            let x = (Double(i) / Double(totalTicks)) * size.width
                            let isCenter = i == totalTicks / 2
                            let isFullStop = i % 3 == 0
                            let h: CGFloat = isCenter ? 18 : (isFullStop ? 12 : 6)
                            var path = Path()
                            let y0 = (size.height - h) / 2
                            path.move(to: CGPoint(x: x, y: y0))
                            path.addLine(to: CGPoint(x: x, y: y0 + h))
                            let color = isCenter
                                ? Color.white
                                : Color.white.opacity(isFullStop ? 0.55 : 0.25)
                            context.stroke(path, with: .color(color), lineWidth: isCenter ? 1.8 : 1.0)
                        }
                    }

                    // Active fill from center to needle
                    let centerX = width / 2
                    let barLeft = min(centerX, indicatorX)
                    let barWidth = max(abs(indicatorX - centerX), 0)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(needleColor.opacity(0.65))
                        .frame(width: barWidth, height: 3.5)
                        .offset(x: barLeft)

                    // Needle pointer
                    RoundedRectangle(cornerRadius: 2)
                        .fill(needleColor)
                        .frame(width: 4, height: 22)
                        .shadow(color: needleColor.opacity(0.8), radius: 5)
                        .offset(x: max(min(indicatorX - 2, width - 4), 0))
                }
            }
            .frame(height: 22)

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
                .monoNumeric(9.5, weight: .medium)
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
