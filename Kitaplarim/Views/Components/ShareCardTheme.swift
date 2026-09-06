//
//  ShareCardTheme.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

// MARK: - Social Share Card Theme Presets
enum ShareCardTheme: String, CaseIterable, Identifiable {
    case midnight = "Gece"
    case sunset = "Gün Batımı"
    case amber = "Sıcak Amber"
    case emerald = "Zümrüt"
    case minimalist = "Minimal"

    var id: String { rawValue }

    var gradientColors: [Color] {
        switch self {
        case .midnight:
            return [Color(hex: "0F172A") ?? .black, Color(hex: "1E1B4B") ?? .indigo, Color(hex: "312E81") ?? .purple]
        case .sunset:
            return [Color(hex: "4C1D95") ?? .purple, Color(hex: "831843") ?? .pink, Color(hex: "9A3412") ?? .orange]
        case .amber:
            return [Color(hex: "451A03") ?? .brown, Color(hex: "78350F") ?? .orange, Color(hex: "92400E") ?? .yellow]
        case .emerald:
            return [Color(hex: "064E3B") ?? .teal, Color(hex: "065F46") ?? .green, Color(hex: "134E4A") ?? .teal]
        case .minimalist:
            return [Color(hex: "18181B") ?? .gray, Color(hex: "27272A") ?? .black]
        }
    }

    var accentColor: Color {
        switch self {
        case .midnight: return .indigo
        case .sunset: return .pink
        case .amber: return .orange
        case .emerald: return .mint
        case .minimalist: return .white
        }
    }
}

// Backward compatibility for existing references
typealias QuoteCardTheme = ShareCardTheme
