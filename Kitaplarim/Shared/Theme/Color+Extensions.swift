//
//  Color+Extensions.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import SwiftUI
import UIKit

extension Color {
    /// Initialize a Color from a 6-character hex string (e.g. "#FF5733" or "FF5733")
    init?(hex: String) {
        let hexString = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard hexString.count == 6, let intVal = UInt64(hexString, radix: 16) else { return nil }
        let r = Double((intVal >> 16) & 0xFF) / 255.0
        let g = Double((intVal >> 8) & 0xFF) / 255.0
        let b = Double(intVal & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }

    init(hex: String, fallback: Color = .gray) {
        if let parsed = Color(hex: hex) {
            self = parsed
        } else {
            self = fallback
        }
    }

    static func dynamic(light: Color, dark: Color) -> Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
    /// Converts SwiftUI Color to Hex string (e.g. "4F46E5")
    func toHex() -> String? {
        guard let components = UIColor(self).cgColor.components, components.count >= 3 else { return nil }
        let r = Int(components[0] * 255.0)
        let g = Int(components[1] * 255.0)
        let b = Int(components[2] * 255.0)
        return String(format: "%02X%02X%02X", r, g, b)
    }

    /// Resolves standard theme palette names to SwiftUI Color
    static func named(_ name: String) -> Color? {
        switch name.lowercased() {
        case "library": return AppColors.primaryFill
        case "brass":   return AppColors.brass
        case "indigo":  return .indigo
        case "purple":  return .purple
        case "blue":    return .blue
        case "teal":    return .teal
        case "green":   return .green
        case "orange":  return .orange
        case "red":     return .red
        case "pink":    return .pink
        case "brown":   return .brown
        case "gray":    return .gray
        case "mint":    return .mint
        case "cyan":    return .cyan
        case "yellow":  return .yellow
        default:        return nil
        }
    }
}
