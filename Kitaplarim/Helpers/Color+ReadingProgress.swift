//
//  Color+ReadingProgress.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

extension Color {
    /// Returns a smoothly interpolated color from Indigo -> Purple -> Warm Orange -> Emerald Green
    /// Transitions are mathematically blended across ratio (0.0 to 1.0) without discrete jumps.
    static func readingProgressColor(for ratio: Double) -> Color {
        let clamped = min(max(ratio, 0.0), 1.0)

        // Color stops in standard RGB (0.0 - 1.0)
        // Stop 0: 0.00 -> Indigo        (R: 0.31, G: 0.27, B: 0.90)
        // Stop 1: 0.35 -> Purple        (R: 0.60, G: 0.20, B: 0.92)
        // Stop 2: 0.70 -> Warm Orange   (R: 0.98, G: 0.58, B: 0.05)
        // Stop 3: 1.00 -> Emerald Green (R: 0.06, G: 0.75, B: 0.45)

        let r, g, b: Double

        if clamped < 0.35 {
            let t = clamped / 0.35
            r = 0.31 + t * (0.60 - 0.31)
            g = 0.27 + t * (0.20 - 0.27)
            b = 0.90 + t * (0.92 - 0.90)
        } else if clamped < 0.70 {
            let t = (clamped - 0.35) / 0.35
            r = 0.60 + t * (0.98 - 0.60)
            g = 0.20 + t * (0.58 - 0.20)
            b = 0.92 + t * (0.05 - 0.92)
        } else {
            let t = (clamped - 0.70) / 0.30
            r = 0.98 + t * (0.06 - 0.98)
            g = 0.58 + t * (0.75 - 0.58)
            b = 0.05 + t * (0.45 - 0.05)
        }

        return Color(red: r, green: g, blue: b)
    }
}
