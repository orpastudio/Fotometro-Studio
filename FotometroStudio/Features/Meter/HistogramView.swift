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
                        colors: [Color.white.opacity(0.65), Color.white.opacity(0.12)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            .frame(height: 30)

            HStack(spacing: 8) {
                Circle()
                    .fill(shadowClipPercent > 10 ? MeterTheme.liquidIce : Color.white.opacity(0.25))
                    .frame(width: 5, height: 5)
                Text(String(format: "S %.0f%%", shadowClipPercent))
                    .monoNumeric(8.5, weight: .medium)
                    .foregroundStyle(shadowClipPercent > 10 ? MeterTheme.liquidIce : MeterTheme.textMuted)
                Spacer()
                Text(String(format: "L %.0f%%", highlightClipPercent))
                    .monoNumeric(8.5, weight: .medium)
                    .foregroundStyle(highlightClipPercent > 6 ? MeterTheme.alertRed : MeterTheme.textMuted)
                Circle()
                    .fill(highlightClipPercent > 6 ? MeterTheme.alertRed : Color.white.opacity(0.25))
                    .frame(width: 5, height: 5)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.7)
        )
    }
}
