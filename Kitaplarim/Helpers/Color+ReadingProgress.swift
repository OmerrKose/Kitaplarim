//
//  Color+ReadingProgress.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

extension Color {
    /// Returns dynamic theme color based on reading progress percentage (0.0 to 1.0)
    /// - < 35%: Indigo (Beginning)
    /// - 35% - 64%: Purple (Steady progress)
    /// - 65% - 89%: Orange (Close to finish)
    /// - >= 90%: Green (Finish line)
    static func readingProgressColor(for ratio: Double) -> Color {
        if ratio >= 0.90 {
            return .green
        } else if ratio >= 0.65 {
            return .orange
        } else if ratio >= 0.35 {
            return .purple
        } else {
            return .indigo
        }
    }
}
