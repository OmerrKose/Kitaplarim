//
//  Color+ReadingProgress.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

extension Color {
    /// Returns a calm, elegant color for reading progress:
    /// Starts with the calm brand primary/accent and softly transitions to success green at 100%.
    static func readingProgressColor(for ratio: Double) -> Color {
        let clamped = min(max(ratio, 0.0), 1.0)
        if clamped >= 0.99 {
            return AppColors.success
        }
        // Smoothly blend from subtle indigo/accent to success green
        // Start: RGB (0.35, 0.35, 0.85) -> End: RGB (0.15, 0.68, 0.38)
        let r = 0.35 + clamped * (0.15 - 0.35)
        let g = 0.35 + clamped * (0.68 - 0.35)
        let b = 0.85 + clamped * (0.38 - 0.85)
        return Color(red: r, green: g, blue: b)
    }
}
