import SwiftUI

enum MeterTheme {
    static let oledBlack = Color.black
    static let elevatedSurface = Color(white: 0.08, opacity: 0.92)
    static let glassFill = Color(white: 0.09, opacity: 0.68)
    static let hairline = Color.white.opacity(0.20)
    static let studioOrange = Color(red: 1.0, green: 0.416, blue: 0.102)     // #FF6A1A
    static let studioAmber = Color(red: 1.0, green: 0.624, blue: 0.180)      // #FF9F2E
    static let liquidIce = Color(red: 0.392, green: 0.824, blue: 1.0)        // #64D2FF
    static let safeGreen = Color(red: 0.298, green: 0.851, blue: 0.392)      // #4CD964
    static let alertRed = Color(red: 1.0, green: 0.271, blue: 0.227)         // #FF453A
    static let textPrimary = Color.white.opacity(0.96)
    static let textSecondary = Color.white.opacity(0.68)
    static let textMuted = Color.white.opacity(0.42)
    static let activeInk = Color.black.opacity(0.92)
}

struct StudioGlassCard: ViewModifier {
    var cornerRadius: CGFloat = 22
    var accentBorder: Color? = nil

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(white: 0.07, opacity: 0.82))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.09), Color.clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: accentBorder.map {
                                [$0.opacity(0.75), $0.opacity(0.22), $0.opacity(0.45)]
                            } ?? [
                                Color.white.opacity(0.32),
                                Color.white.opacity(0.08),
                                Color.white.opacity(0.18)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: accentBorder != nil ? 1.1 : 0.85
                    )
            )
            .shadow(color: Color.black.opacity(0.35), radius: 10, y: 3)
    }
}

struct StudioGlassCapsule: ViewModifier {
    var isActive: Bool
    var activeColor: Color = MeterTheme.studioOrange

    func body(content: Content) -> some View {
        content
            .background(
                Capsule(style: .continuous)
                    .fill(
                        isActive
                            ? AnyShapeStyle(
                                LinearGradient(
                                    colors: [activeColor, activeColor.opacity(0.84)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            : AnyShapeStyle(Color(white: 0.08, opacity: 0.72))
                    )
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        isActive
                            ? Color.white.opacity(0.45)
                            : Color.white.opacity(0.22),
                        lineWidth: 0.85
                    )
            )
    }
}

extension View {
    func studioCard(cornerRadius: CGFloat = 22, accentBorder: Color? = nil) -> some View {
        modifier(StudioGlassCard(cornerRadius: cornerRadius, accentBorder: accentBorder))
    }

    func studioCapsule(active: Bool = false, color: Color = MeterTheme.studioOrange) -> some View {
        modifier(StudioGlassCapsule(isActive: active, activeColor: color))
    }

    func monoNumeric(_ size: CGFloat = 14, weight: Font.Weight = .semibold) -> some View {
        self.font(.system(size: size, weight: weight, design: .monospaced))
            .monospacedDigit()
    }
}
