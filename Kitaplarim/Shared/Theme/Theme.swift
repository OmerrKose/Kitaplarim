//
//  Theme.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import SwiftUI

// MARK: - AppColors
/// Semantic palette designed for a warm, literary Old Bookshop / Library Card aesthetic.
enum AppColors {
    // Primary Brand & Accent (Burgundy)
    static let primary = Color.dynamic(light: Color(hex: "#7A2632", fallback: .red), dark: Color(hex: "#C06B75", fallback: .pink))
    static let primaryFill = Color.dynamic(light: Color(hex: "#7A2632", fallback: .red), dark: Color(hex: "#8E3641", fallback: .red))
    static let onPrimary = Color.dynamic(light: .white, dark: Color(hex: "#1A1714", fallback: .black))
    static let onPrimaryFill = Color.white
    static let primaryLight = primary.opacity(0.12)
    static let secondary = Color(uiColor: .secondaryLabel)
    static let accent = Color.dynamic(light: Color(hex: "#7A2632", fallback: .red), dark: Color(hex: "#E0939B", fallback: .pink))

    // Canvas & Surfaces (Warm Paper & Crisp Reading Surfaces)
    static let background = Color.dynamic(light: Color(hex: "#F9F7F2", fallback: .white), dark: Color(hex: "#16120F", fallback: .black))
    static let groupedBackground = background
    static let surface = Color.dynamic(light: Color(hex: "#FFFDF8", fallback: .white), dark: Color(hex: "#211B16", fallback: .black))
    static let card = surface
    static let cardBackground = surface
    static let secondarySurface = Color.dynamic(light: Color(hex: "#F4F0E8", fallback: .gray), dark: Color(hex: "#28241F", fallback: .gray))
    static let border = Color.dynamic(light: Color(hex: "#E8E2D6", fallback: .gray), dark: Color(hex: "#3A2F26", fallback: .gray))
    // Typography Labels
    static let textPrimary = Color.dynamic(light: Color(hex: "#2B2520", fallback: .black), dark: Color(hex: "#EDE6DA", fallback: .white))
    static let textSecondary = Color.dynamic(light: Color(hex: "#6B6258", fallback: .gray), dark: Color(hex: "#A89E92", fallback: .gray))
    static let textTertiary = Color.dynamic(light: Color(hex: "#948B7E", fallback: .gray), dark: Color(hex: "#7A7268", fallback: .gray))
    static let primaryText = textPrimary
    static let secondaryText = textSecondary
    static let tertiaryText = textTertiary

    // Reading Status Semantic Colors
    static let statusWantToRead = Color.dynamic(light: Color(hex: "#4E6478", fallback: .gray), dark: Color(hex: "#9AA8B8", fallback: .gray))
    static let statusReading = Color.dynamic(light: Color(hex: "#946018", fallback: .orange), dark: Color(hex: "#D9A04A", fallback: .yellow))
    static let statusRead = Color.dynamic(light: Color(hex: "#4D6B4A", fallback: .green), dark: Color(hex: "#8FAF89", fallback: .green))
    static let statusDidNotFinish = Color.dynamic(light: Color(hex: "#7B4F6A", fallback: .purple), dark: Color(hex: "#C08AAA", fallback: .purple))

    // Status fallbacks
    static let success = statusRead
    static let warning = statusReading
    static let destructive = Color.dynamic(light: Color(hex: "#C62828", fallback: .red), dark: Color(hex: "#FF6B6B", fallback: .red))
    static let info = statusWantToRead

    // Dividers & Fills
    static let separator = border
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

    // Search / Specialized Badges (Dynamic Type relative)
    static let scopeTab = Font.subheadline.weight(.semibold)
    static let resultHeader = Font.footnote.weight(.semibold)
    static let statusBadgeLarge = Font.caption2.weight(.bold)
    static let statusBadgeSmall = Font.caption2.weight(.semibold)

    // Editorial / Bookish Typography
    static let display = Font.system(.title2, design: .serif).bold()
    static let cardTitle = Font.system(.title3, design: .serif).bold()
    static let bookTitle = Font.system(.headline, design: .serif).weight(.semibold)
    static let bookAuthor = Font.system(.subheadline, design: .serif).italic()
    static let smallCaps = Font.system(.caption2).weight(.semibold)
    static let smallCapsTracking: CGFloat = 1.5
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
enum AppRadius {
    static let small: CGFloat = 4
    static let medium: CGFloat = 6
    static let large: CGFloat = 8
    static let extraLarge: CGFloat = 10
    static let capsule: CGFloat = 9999

    static let xs: CGFloat = 3
    static let sm: CGFloat = 4
    static let md: CGFloat = 6
    static let lg: CGFloat = 8
    static let xl: CGFloat = 10
    static let card: CGFloat = 6
    static let button: CGFloat = 6
    static let badge: CGFloat = 2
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

    /// Applies the user's selected app color scheme (system, light, or dark).
    func appColorScheme() -> some View {
        modifier(AppColorSchemeModifier())
    }
}

private struct AppColorSchemeModifier: ViewModifier {
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"

    private var preferredColorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }

    func body(content: Content) -> some View {
        content
            .preferredColorScheme(preferredColorScheme)
    }
}

// MARK: - ThemeManager
enum ThemeManager {
    @MainActor
    static func configureNavigationBarAppearance() {
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        navAppearance.backgroundColor = .clear
        navAppearance.backgroundEffect = nil
        navAppearance.shadowColor = .clear
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
    }
}
