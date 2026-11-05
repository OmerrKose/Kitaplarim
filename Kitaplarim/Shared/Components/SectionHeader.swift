//
//  SectionHeader.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 05.11.2026.
//

import SwiftUI

/// Editorial bookish section header with serif title, fleuron, border rule, and small-caps count.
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

            Text("❦")
                .font(.system(size: 18, design: .serif))
                .foregroundStyle(AppColors.primary)
                .alignmentGuide(.firstTextBaseline) { d in
                    d[.firstTextBaseline]
                }

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)
                .alignmentGuide(.firstTextBaseline) { d in
                    d[VerticalAlignment.center] + 5
                }

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(AppTypography.smallCaps)
                        .tracking(AppTypography.smallCapsTracking)
                        .textCase(.uppercase)
                        .foregroundStyle(AppColors.primary)
                        .lineLimit(1)
                        .fixedSize()
                }
                .buttonStyle(.plain)
                .alignmentGuide(.firstTextBaseline) { d in
                    d[.firstTextBaseline]
                }
            } else if let count {
                if let action {
                    Button(action: action) {
                        countLabel(count)
                    }
                    .buttonStyle(.plain)
                    .alignmentGuide(.firstTextBaseline) { d in
                        d[.firstTextBaseline]
                    }
                } else {
                    countLabel(count)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(count != nil ? "\(title), \(count!) \(countUnit ?? "kitap")" : title)
    }

    private func countLabel(_ count: Int) -> some View {
        let unit = countUnit ?? "KİTAP"
        return Text("\(count) \(unit)")
            .font(AppTypography.smallCaps)
            .tracking(AppTypography.smallCapsTracking)
            .textCase(.uppercase)
            .foregroundStyle(AppColors.textSecondary)
            .lineLimit(1)
            .fixedSize()
    }
}
