//
//  ShareCardTheme.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

// MARK: - Social Share Card Theme Presets
enum ShareCardTheme: String, CaseIterable, Identifiable {
    case parchment  = "Keten & Kağıt"
    case midnight   = "Gece Mavisi"
    case bordeaux   = "Editoryal Bordo"
    case emerald    = "Derin Orman"
    case amber      = "Sıcak Amber"
    case minimalist = "Monokrom"

    var id: String { rawValue }

    var isLight: Bool {
        self == .parchment
    }

    var gradientColors: [Color] {
        switch self {
        case .parchment:
            return [Color(hex: "FAF7F0") ?? .white, Color(hex: "F2EAE0") ?? .white]
        case .midnight:
            return [Color(hex: "0A0F1D") ?? .black, Color(hex: "131B32") ?? .indigo, Color(hex: "1F294D") ?? .purple]
        case .bordeaux:
            return [Color(hex: "230B10") ?? .black, Color(hex: "3C101A") ?? .purple, Color(hex: "4D1522") ?? .pink]
        case .emerald:
            return [Color(hex: "05241C") ?? .black, Color(hex: "0B3B2E") ?? .teal, Color(hex: "114D3C") ?? .green]
        case .amber:
            return [Color(hex: "2E1404") ?? .black, Color(hex: "4D220A") ?? .brown, Color(hex: "662E0E") ?? .orange]
        case .minimalist:
            return [Color(hex: "141416") ?? .black, Color(hex: "1C1C20") ?? .gray]
        }
    }
    var swatchColor: Color {
        gradientColors.first ?? .black
    }


    var textColor: Color {
        isLight ? (Color(hex: "1C1917") ?? .black) : .white
    }

    var secondaryTextColor: Color {
        isLight ? (Color(hex: "78716C") ?? .secondary) : Color.white.opacity(0.75)
    }

    var badgeBackground: Color {
        isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.14)
    }

    var badgeForeground: Color {
        isLight ? (Color(hex: "292524") ?? .primary) : .white
    }

    var accentColor: Color {
        switch self {
        case .parchment: return Color(hex: "B45309") ?? .orange
        case .midnight: return .indigo
        case .bordeaux: return Color(hex: "E11D48") ?? .pink
        case .emerald: return Color(hex: "059669") ?? .teal
        case .amber: return .orange
        case .minimalist: return isLight ? .black : .white
        }
    }
}

// Backward compatibility for existing references
typealias QuoteCardTheme = ShareCardTheme
