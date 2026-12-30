import UIKit

@MainActor
enum HapticsManager {
    private static let selection = UISelectionFeedbackGenerator()
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let notification = UINotificationFeedbackGenerator()

    static func prepare() {
        selection.prepare()
        light.prepare()
    }

    static func tick() {
        selection.selectionChanged()
        selection.prepare()
    }

    static func tap() {
        light.impactOccurred()
    }

    static func lock() {
        medium.impactOccurred()
    }

    static func alertPulse() {
        heavy.impactOccurred()
    }

    static func success() {
        notification.notificationOccurred(.success)
    }

    static func warning() {
        notification.notificationOccurred(.warning)
    }
}
