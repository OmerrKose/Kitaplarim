//
//  Theme.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import SwiftUI

// AppColors — all semantic colors used in the app
// These mirror what's already used: .indigo (primary), .systemBackground, .systemGroupedBackground, etc.
enum AppColors {
    static let primary = Color.indigo
    static let primaryLight = Color.indigo.opacity(0.12)
    static let accent = Color.purple
    static let surface = Color(uiColor: .secondarySystemBackground)
    static let groupedBackground = Color(uiColor: .systemGroupedBackground)
    static let cardBackground = Color(uiColor: .systemBackground)
    static let separator = Color(uiColor: .separator)
    static let tertiaryFill = Color(uiColor: .tertiarySystemFill)
}

// AppFonts — typography presets
enum AppFonts {
    static let largeTitle = Font.largeTitle.bold()
    static let title = Font.title2.bold()
    static let headline = Font.headline
    static let body = Font.body
    static let bodyMedium = Font.system(.body, weight: .medium)
    static let subheadline = Font.subheadline
    static let caption = Font.caption
    static let captionBold = Font.caption.bold()
    static let captionSmall = Font.caption2
    // Search/UI
    static let scopeTab = Font.system(size: 14, weight: .semibold)
    static let resultHeader = Font.system(size: 13, weight: .semibold)
    static let statusBadgeLarge = Font.system(size: 11, weight: .bold)
    static let statusBadgeSmall = Font.system(size: 9, weight: .bold)
}

// AppSpacing — spacing constants
enum AppSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
    // Component specific
    static let cardPadding: CGFloat = 12
    static let sectionPadding: CGFloat = 20
    static let rowPadding: CGFloat = 14
}

// AppRadius — corner radius constants
enum AppRadius {
    static let xs: CGFloat = 6
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
    static let card: CGFloat = 10
    static let badge: CGFloat = 20 // Capsule approx
}

// AppShadow — shadow presets as ViewModifiers or direct values
struct AppShadow {
    struct Config {
        let color: Color
        let radius: CGFloat
        let x: CGFloat
        let y: CGFloat
    }
    static let light = Config(color: .black.opacity(0.12), radius: 4, x: 0, y: 2)
    static let medium = Config(color: .black.opacity(0.20), radius: 8, x: 0, y: 4)
    static let heavy = Config(color: .black.opacity(0.35), radius: 24, x: 0, y: 12)
    static let heavySecondary = Config(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
    static let card = Config(color: .black.opacity(0.18), radius: 3, x: 0, y: 2)
}

// AppAnimation — animation presets
enum AppAnimation {
    static let spring = Animation.spring(response: 0.35, dampingFraction: 0.7)
    static let springSnappy = Animation.spring(response: 0.25, dampingFraction: 0.75)
    static let springBouncy = Animation.spring(response: 0.55, dampingFraction: 0.65)
    static let easeOut = Animation.easeOut(duration: 0.25)
    static let easeInOut = Animation.easeInOut(duration: 0.2)
    static let statusChange = Animation.spring(response: 0.3, dampingFraction: 0.7)
}

// View extension for applying shadow from config
extension View {
    func appShadow(_ config: AppShadow.Config) -> some View {
        shadow(color: config.color, radius: config.radius, x: config.x, y: config.y)
    }
}
