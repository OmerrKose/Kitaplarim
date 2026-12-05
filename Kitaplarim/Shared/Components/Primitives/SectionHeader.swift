//
//  SectionHeader.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 05.11.2026.
//

import SwiftUI

/// Quiet editorial section header with serif title and optional trailing action.
struct SectionHeader: View {
    let title: String
    var count: Int? = nil
    var countUnit: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppSpacing.sm) {
            Text(title)
                .font(AppTypography.display)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1)
                .layoutPriority(1)

            Spacer(minLength: 8)

            if let action {
                Button(action: action) {
                    Text(actionTitle ?? "Tümü")
                        .font(AppTypography.subheadlineBold)
                        .foregroundStyle(AppColors.primary)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(count != nil ? "\(title), \(count!) \(countUnit ?? "kitap")" : title)
    }
}
