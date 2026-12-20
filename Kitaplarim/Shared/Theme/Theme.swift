//
//  Theme.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import SwiftUI

// MARK: - AppColors
/// "Kütüphane yeşili": deep bookcloth green on warm paper, brass for stars and achievements.
/// Contrast targets (WCAG, on `card`): body text ≥ 4.5 incl. `textTertiary`; card vs background ≈ 1.15 so cards read as raised.
enum AppColors {
    // Primary Brand (Bookcloth Green). `primary` is for text/icons/tints; `primaryFill` is for filled buttons under white text.
    static let primary = Color.dynamic(light: Color(hex: "#2F5D4A", fallback: .green), dark: Color(hex: "#86BDA2", fallback: .green))
    static let primaryFill = Color.dynamic(light: Color(hex: "#2F5D4A", fallback: .green), dark: Color(hex: "#2E6A51", fallback: .green))
    static let onPrimary = Color.dynamic(light: .white, dark: Color(hex: "#17140F", fallback: .black))
    static let onPrimaryFill = Color.white
    static let primaryLight = primary.opacity(0.12)
    static let accent = primary
    /// Brass: ratings, streak flames, unlocked badges. Decorative only; never body text in light mode.
    static let brass = Color.dynamic(light: Color(hex: "#B8862B", fallback: .orange), dark: Color(hex: "#E0B455", fallback: .yellow))

    // Canvas & Surfaces (Warm Paper / Night Library Dark)
    static let background = Color.dynamic(light: Color(hex: "#F0ECE2", fallback: .white), dark: Color(hex: "#17140F", fallback: .black))
    static let groupedBackground = background
    static let surface = Color.dynamic(light: Color(hex: "#FFFCF5", fallback: .white), dark: Color(hex: "#221E17", fallback: .black))
    static let card = surface
    static let secondarySurface = Color.dynamic(light: Color(hex: "#E9E4D6", fallback: .gray), dark: Color(hex: "#2C271E", fallback: .gray))
    static let border = Color.dynamic(light: Color(hex: "#D9D1BE", fallback: .gray), dark: Color(hex: "#3A3428", fallback: .gray))
    // Typography Labels
    static let textPrimary = Color.dynamic(light: Color(hex: "#22261F", fallback: .black), dark: Color(hex: "#E8E2D0", fallback: .white))
    static let textSecondary = Color.dynamic(light: Color(hex: "#565A4E", fallback: .gray), dark: Color(hex: "#A9AFA3", fallback: .gray))
    static let textTertiary = Color.dynamic(light: Color(hex: "#686B5E", fallback: .gray), dark: Color(hex: "#8A9085", fallback: .gray))
    static let primaryText = textPrimary
    static let secondaryText = textSecondary
    static let tertiaryText = textTertiary

    // Reading Status Semantic Colors (kept apart from the green brand: read = brass seal, reading = copper)
    static let statusWantToRead = Color.dynamic(light: Color(hex: "#4E6478", fallback: .gray), dark: Color(hex: "#9AA8B8", fallback: .gray))
    static let statusReading = Color.dynamic(light: Color(hex: "#A0561E", fallback: .orange), dark: Color(hex: "#E3A06A", fallback: .orange))
    static let statusRead = Color.dynamic(light: Color(hex: "#8A6A1F", fallback: .yellow), dark: Color(hex: "#D6B65F", fallback: .yellow))
    static let statusDidNotFinish = Color.dynamic(light: Color(hex: "#7B4F6A", fallback: .purple), dark: Color(hex: "#C08AAA", fallback: .purple))

    // Status fallbacks
    static let success = primary
    static let warning = statusReading
    static let destructive = Color.dynamic(light: Color(hex: "#B3261E", fallback: .red), dark: Color(hex: "#FF8A80", fallback: .red))
    static let info = statusWantToRead

    /// Categorical series for charts (genres etc.): earthy, distinct in both themes.
    static let chartSeries: [Color] = [primary, brass, statusReading, statusWantToRead, statusDidNotFinish, Color.dynamic(light: Color(hex: "#3F7A7A", fallback: .teal), dark: Color(hex: "#7FC4C1", fallback: .teal))]

    // Dividers
    static let separator = border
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

    // Editorial / Bookish Typography (Literata OFL 1.1, single source of truth)
    enum LiterataWeight {
        case regular
        case italic
        case semiBold
        case semiBoldItalic
        case bold

        var fontName: String {
            switch self {
            case .regular: return "Literata-Regular"
            case .italic: return "Literata-Italic"
            case .semiBold: return "Literata-SemiBold"
            case .semiBoldItalic: return "Literata-SemiBoldItalic"
            case .bold: return "Literata-Bold"
            }
        }
    }

    static func literata(_ weight: LiterataWeight, size: CGFloat) -> Font {
        Font.custom(weight.fontName, size: size)
    }

    static func literata(_ weight: LiterataWeight, size: CGFloat, relativeTo textStyle: Font.TextStyle) -> Font {
        Font.custom(weight.fontName, size: size, relativeTo: textStyle)
    }

    static let display = literata(.bold, size: 22, relativeTo: .title2)
    static let cardTitle = literata(.bold, size: 20, relativeTo: .title3)
    static let bookTitle = literata(.semiBold, size: 17, relativeTo: .headline)
    static let bookAuthor = literata(.semiBoldItalic, size: 15, relativeTo: .subheadline)
}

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
    static let xs: CGFloat = 4      // küçük iç öğe, ince şerit
    static let sm: CGFloat = 8      // küçük thumbnail, çip içi
    static let md: CGFloat = 12     // kart içindeki iç yüzey, alan, segment, toast
    static let lg: CGFloat = 16     // kart
    static let card: CGFloat = lg
    static let field: CGFloat = md
    static let thumbnail: CGFloat = sm
    static let cover: CGFloat = xs  // kitap kapağı (BookCoverView varsayılanı)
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
    static let softCard = Config(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    static let floating = Config(color: .black.opacity(0.10), radius: 16, x: 0, y: 6)

    // Legacy compatibility configs (softened)
    static let light = Config(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    static let medium = Config(color: .black.opacity(0.08), radius: 8, x: 0, y: 3)
    static let heavy = Config(color: .black.opacity(0.12), radius: 16, x: 0, y: 6)
    static let heavySecondary = Config(color: .black.opacity(0.06), radius: 8, x: 0, y: 3)
}

// MARK: - AppAnimation
/// Restrained motion tokens. Curves follow the strong ease-out / ease-in-out used across the app;
/// UI motion stays under 300 ms, sheets and progress fills may run longer.
enum AppAnimation {
    static let spring = Animation.spring(response: 0.35, dampingFraction: 0.8)
    static let springSnappy = Animation.spring(response: 0.25, dampingFraction: 0.85)
    static let springBouncy = Animation.spring(response: 0.45, dampingFraction: 0.75)
    static let easeOut = Animation.timingCurve(0.23, 1, 0.32, 1, duration: 0.25)
    static let easeInOut = Animation.timingCurve(0.77, 0, 0.175, 1, duration: 0.3)
    static let statusChange = Animation.spring(response: 0.3, dampingFraction: 0.8)
    /// Press feedback: fast in, so the control answers the finger immediately.
    static let press = Animation.timingCurve(0.23, 1, 0.32, 1, duration: 0.16)
    /// Data fills (progress rings, bars): settle without overshoot, values must not bounce past their real number.
    static let progressFill = Animation.timingCurve(0.23, 1, 0.32, 1, duration: 0.6)

    /// Returns a subtle 150ms opacity-friendly curve when Reduce Motion is enabled (T-27 K3).
    static func adaptive(_ animation: Animation, reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : animation
    }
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
