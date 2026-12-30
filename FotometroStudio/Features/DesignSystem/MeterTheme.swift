import Foundation
import SwiftUI

// MARK: - App Metadata & Copyright

enum AppInfo {
    static let appName = "Fotómetro Studio"
    static let organization = "ORPA Studio"
    static let copyrightLine = "© 2026 ORPA Studio · Todos los derechos reservados"

    static var shortVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.1"
    }

    static var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    static var versionDisplay: String {
        "v\(shortVersion) (Build \(buildNumber))"
    }
}

// MARK: - OLED + Liquid Glass Design Tokens

enum MeterTheme {
    static let oledBlack = Color.black
    static let obsidianTint = Color(red: 0.055, green: 0.058, blue: 0.068)
    static let studioOrange = Color(red: 1.0, green: 0.416, blue: 0.102)     // #FF6A1A
    static let studioAmber = Color(red: 1.0, green: 0.624, blue: 0.180)      // #FF9F2E
    static let liquidIce = Color(red: 0.392, green: 0.824, blue: 1.0)        // #64D2FF
    static let safeGreen = Color(red: 0.298, green: 0.851, blue: 0.392)      // #4CD964
    static let alertRed = Color(red: 1.0, green: 0.271, blue: 0.227)         // #FF453A
    static let textPrimary = Color.white.opacity(0.97)
    static let textSecondary = Color.white.opacity(0.72)
    static let textMuted = Color.white.opacity(0.46)
    static let activeInk = Color.black.opacity(0.92)
}

// MARK: - Ambient Gradient Backdrop (for secondary screens)

struct StudioGradientBackdrop: View {
    var accent: Color = MeterTheme.studioOrange

    var body: some View {
        ZStack {
            MeterTheme.oledBlack.ignoresSafeArea()

            RadialGradient(
                colors: [accent.opacity(0.18), Color.clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 360
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [Color(white: 0.22, opacity: 0.22), Color.clear],
                center: .bottomLeading,
                startRadius: 30,
                endRadius: 420
            )
            .ignoresSafeArea()
        }
    }
}

// MARK: - Liquid Glass Surfaces (iOS 17 – iOS 27.3 compatible)

struct LiquidGlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 24
    var tintOpacity: Double = 0.38
    var accentBorder: Color? = nil

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(MeterTheme.obsidianTint.opacity(tintOpacity))
                    shape.fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.15),
                                Color.white.opacity(0.03),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: accentBorder.map {
                            [$0.opacity(0.85), $0.opacity(0.22), Color.white.opacity(0.28)]
                        } ?? [
                            Color.white.opacity(0.46),
                            Color.white.opacity(0.10),
                            Color.white.opacity(0.24)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: accentBorder != nil ? 1.15 : 0.9
                )
            }
            .shadow(color: Color.black.opacity(0.42), radius: 16, y: 6)
    }
}

struct LiquidGlassCapsuleModifier: ViewModifier {
    var isActive: Bool
    var activeColor: Color = MeterTheme.studioOrange
    var tintOpacity: Double = 0.40

    func body(content: Content) -> some View {
        let shape = Capsule(style: .continuous)
        content
            .background {
                if isActive {
                    ZStack {
                        shape.fill(
                            LinearGradient(
                                colors: [activeColor, activeColor.opacity(0.84)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        shape.fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.28), Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                    }
                } else {
                    ZStack {
                        shape.fill(.ultraThinMaterial)
                        shape.fill(MeterTheme.obsidianTint.opacity(tintOpacity))
                        shape.fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.16), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: isActive
                            ? [Color.white.opacity(0.75), Color.white.opacity(0.28)]
                            : [Color.white.opacity(0.46), Color.white.opacity(0.12), Color.white.opacity(0.26)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: isActive ? 0.95 : 0.85
                )
            }
            .shadow(color: Color.black.opacity(0.32), radius: 8, y: 3)
    }
}

/// Editorial Section Subtitle Bar (adds crisp 1-line explanations everywhere).
struct SectionHintHeader: View {
    let title: String
    let subtitle: String
    var accent: Color = MeterTheme.studioOrange

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 10.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(accent)
            Text(subtitle)
                .font(.system(size: 11.5, weight: .regular))
                .foregroundStyle(MeterTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Minimal App Version & Copyright Footer Card.
struct AppVersionFooterCard: View {
    var body: some View {
        VStack(spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: "scope")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(MeterTheme.studioOrange)
                Text(AppInfo.appName)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(MeterTheme.textPrimary)
                Text(AppInfo.versionDisplay)
                    .monoNumeric(11, weight: .semibold)
                    .foregroundStyle(MeterTheme.textMuted)
            }
            Text(AppInfo.copyrightLine)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(MeterTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .studioCard(cornerRadius: 20, tintOpacity: 0.45)
    }
}

extension View {
    func studioCard(cornerRadius: CGFloat = 24, tintOpacity: Double = 0.38, accentBorder: Color? = nil) -> some View {
        modifier(LiquidGlassCardModifier(cornerRadius: cornerRadius, tintOpacity: tintOpacity, accentBorder: accentBorder))
    }

    func studioCapsule(active: Bool = false, color: Color = MeterTheme.studioOrange, tintOpacity: Double = 0.40) -> some View {
        modifier(LiquidGlassCapsuleModifier(isActive: active, activeColor: color, tintOpacity: tintOpacity))
    }

    func monoNumeric(_ size: CGFloat = 14, weight: Font.Weight = .semibold) -> some View {
        self.font(.system(size: size, weight: weight, design: .monospaced))
            .monospacedDigit()
    }
}
