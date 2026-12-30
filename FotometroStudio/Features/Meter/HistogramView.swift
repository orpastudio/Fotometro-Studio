import SwiftUI

struct HistogramView: View {
    let bins: [Double]
    let highlightClipPercent: Double
    let shadowClipPercent: Double

    var body: some View {
        VStack(spacing: 3) {
            GeometryReader { geo in
                let count = max(bins.count, 1)
                let w = geo.size.width / CGFloat(count)
                let h = geo.size.height

                Path { path in
                    path.move(to: CGPoint(x: 0, y: h))
                    for (index, value) in bins.enumerated() {
                        let clamped = min(max(value, 0.0), 1.0)
                        let x = CGFloat(index) * w + w * 0.5
                        let y = h - CGFloat(clamped) * (h - 2)
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                    path.addLine(to: CGPoint(x: geo.size.width, y: h))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.80), Color.white.opacity(0.14)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            .frame(height: 30)

            HStack(spacing: 6) {
                Circle()
                    .fill(shadowClipPercent > 10 ? MeterTheme.liquidIce : Color.white.opacity(0.28))
                    .frame(width: 4.5, height: 4.5)
                Text(String(format: "S %.0f%%", shadowClipPercent))
                    .monoNumeric(8.5, weight: .semibold)
                    .foregroundStyle(shadowClipPercent > 10 ? MeterTheme.liquidIce : MeterTheme.textMuted)
                Spacer()
                Text(String(format: "L %.0f%%", highlightClipPercent))
                    .monoNumeric(8.5, weight: .semibold)
                    .foregroundStyle(highlightClipPercent > 6 ? MeterTheme.alertRed : MeterTheme.textMuted)
                Circle()
                    .fill(highlightClipPercent > 6 ? MeterTheme.alertRed : Color.white.opacity(0.28))
                    .frame(width: 4.5, height: 4.5)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .studioCard(cornerRadius: 14, tintOpacity: 0.34)
    }
}
