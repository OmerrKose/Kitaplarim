//
//  BookProgressView.swift
//  Kitaplarim
//
//  Created by Antigravity on 07.09.2026.
//

import SwiftUI

/// Standardized reading progress bar & metric view across all book displays
struct BookProgressView: View {
    let currentPage: Int
    let totalPages: Int
    var isCompact: Bool = false
    var showPageCount: Bool = true

    private var ratio: Double {
        guard totalPages > 0 else { return 0 }
        return min(max(Double(currentPage) / Double(totalPages), 0), 1.0)
    }

    private var percent: Int {
        Int(ratio * 100)
    }

    private var progressColor: Color {
        Color.readingProgressColor(for: ratio)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 2 : 4) {
            HStack(spacing: isCompact ? 6 : 8) {
                // Progress Bar
                ProgressView(value: ratio)
                    .tint(progressColor)
                    .scaleEffect(x: 1, y: isCompact ? 1.0 : 1.2, anchor: .center)

                // Percentage Badge
                Text("%\(percent)")
                    .font(isCompact ? AppTypography.captionSmall.bold() : AppTypography.captionBold)
                    .foregroundStyle(progressColor)
            }

            if showPageCount && totalPages > 0 {
                HStack {
                    Text("\(currentPage) / \(totalPages) sayfa")
                        .font(AppTypography.captionSmall)
                        .foregroundStyle(AppColors.textSecondary)
                    Spacer(minLength: 0)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Okuma ilerlemesi")
        .accessibilityValue("%\(percent), \(currentPage) / \(totalPages) sayfa")
    }
}
