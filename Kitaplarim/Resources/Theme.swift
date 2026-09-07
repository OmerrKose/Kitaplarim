//
//  Theme.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import SwiftUI

// MARK: - AppColors
/// Semantic palette designed for calm, premium personal library aesthetic with full Light/Dark mode support.
enum AppColors {
    // Primary Brand & Accent
    static let primary = Color.indigo
    static let primaryLight = Color.indigo.opacity(0.12)
    static let secondary = Color(uiColor: .secondaryLabel)
    static let accent = Color.indigo

    // Canvas & Surfaces (System-adaptive)
    static let background = Color(uiColor: .systemGroupedBackground)
    static let groupedBackground = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
    static let secondarySurface = Color(uiColor: .tertiarySystemGroupedBackground)

    // Typography Labels
    static let textPrimary = Color(uiColor: .label)
    static let textSecondary = Color(uiColor: .secondaryLabel)
    static let textTertiary = Color(uiColor: .tertiaryLabel)
    static let primaryText = textPrimary
    static let secondaryText = textSecondary
    static let tertiaryText = textTertiary

    // Semantic Status Colors
    static let success = Color.green
    static let warning = Color.orange
    static let destructive = Color.red
    static let info = Color.blue

    // Dividers & Fills
    static let separator = Color(uiColor: .separator)
    static let tertiaryFill = Color(uiColor: .tertiarySystemFill)
    static let quaternaryFill = Color(uiColor: .quaternarySystemFill)
}

// MARK: - AppTypography
/// System-aligned typography presets adhering to Apple Human Interface Guidelines and Dynamic Type.
enum AppTypography {
    static let largeTitle = Font.largeTitle.bold()
    static let title = Font.title2.bold()
    static let title3 = Font.title3.bold()
    static let headline = Font.headline
    static let body = Font.body
    static let bodyMedium = Font.system(.body, weight: .medium)
    static let subheadline = Font.subheadline
    static let subheadlineBold = Font.subheadline.bold()
    static let footnote = Font.footnote
    static let caption = Font.caption
    static let captionBold = Font.caption.bold()
    static let captionSmall = Font.caption2

    // Search / Specialized Badges
    static let scopeTab = Font.system(size: 14, weight: .semibold)
    static let resultHeader = Font.system(size: 13, weight: .semibold)
    static let statusBadgeLarge = Font.system(size: 11, weight: .bold)
    static let statusBadgeSmall = Font.system(size: 9, weight: .bold)
}

/// Backward compatibility alias for AppFonts
typealias AppFonts = AppTypography

// MARK: - AppSpacing
/// Strict, harmonious 4pt/8pt spacing grid.
enum AppSpacing {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48

    // Component-specific semantic spacing
    static let cardPadding: CGFloat = 16
    static let sectionPadding: CGFloat = 20
    static let rowPadding: CGFloat = 12
    static let screenHorizontal: CGFloat = 16
}

// MARK: - AppRadius
/// Continuous corner radius constants for consistent curved shapes.
enum AppRadius {
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let extraLarge: CGFloat = 20
    static let capsule: CGFloat = 9999

    // Aliases & Semantic values
    static let xs: CGFloat = 6
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
    static let card: CGFloat = 16
    static let badge: CGFloat = 9999
}

// MARK: - AppShadow
/// Subtle, refined native shadow presets. Avoids heavy skeuomorphism and excessive blur.
struct AppShadow {
    struct Config {
        let color: Color
        let radius: CGFloat
        let x: CGFloat
        let y: CGFloat
    }

    /// Subtle elevation for cards and buttons
    static let subtle = Config(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    static let card = Config(color: .black.opacity(0.05), radius: 8, x: 0, y: 3)
    static let floating = Config(color: .black.opacity(0.10), radius: 16, x: 0, y: 6)

    // Legacy compatibility configs (softened)
    static let light = Config(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    static let medium = Config(color: .black.opacity(0.08), radius: 8, x: 0, y: 3)
    static let heavy = Config(color: .black.opacity(0.12), radius: 16, x: 0, y: 6)
    static let heavySecondary = Config(color: .black.opacity(0.06), radius: 8, x: 0, y: 3)
}

// MARK: - AppAnimation
/// Restrained, organic system spring animations that provide feedback without distracting.
enum AppAnimation {
    static let spring = Animation.spring(response: 0.35, dampingFraction: 0.8)
    static let springSnappy = Animation.spring(response: 0.25, dampingFraction: 0.85)
    static let springBouncy = Animation.spring(response: 0.45, dampingFraction: 0.75)
    static let easeOut = Animation.easeOut(duration: 0.25)
    static let easeInOut = Animation.easeInOut(duration: 0.2)
    static let statusChange = Animation.spring(response: 0.3, dampingFraction: 0.8)
}

// MARK: - View Extension
extension View {
    func appShadow(_ config: AppShadow.Config) -> some View {
        shadow(color: config.color, radius: config.radius, x: config.x, y: config.y)
    }
}
