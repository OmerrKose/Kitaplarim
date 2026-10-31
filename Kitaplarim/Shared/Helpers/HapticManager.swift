//
//  HapticManager.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import UIKit

enum HapticManager {
    @MainActor private static let lightImpact = UIImpactFeedbackGenerator(style: .light)
    @MainActor private static let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    @MainActor private static let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    @MainActor private static let notificationGenerator = UINotificationFeedbackGenerator()
    @MainActor private static let selectionGenerator = UISelectionFeedbackGenerator()

    @MainActor
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        switch style {
        case .light:
            lightImpact.impactOccurred()
        case .medium:
            mediumImpact.impactOccurred()
        case .heavy:
            heavyImpact.impactOccurred()
        default:
            let generator = UIImpactFeedbackGenerator(style: style)
            generator.impactOccurred()
        }
    }

    @MainActor
    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        notificationGenerator.notificationOccurred(type)
    }

    @MainActor
    static func selection() {
        selectionGenerator.selectionChanged()
    }
}
