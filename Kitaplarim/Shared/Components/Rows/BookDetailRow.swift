//
//  BookDetailRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

struct BookDetailRow: View {
    let icon: String?
    let label: String
    let value: String
    var hasNavigation: Bool = false

    init(icon: String? = nil, label: String, value: String, hasNavigation: Bool = false) {
        self.icon = icon
        self.label = label
        self.value = value
        self.hasNavigation = hasNavigation
    }

    /// Compact variant without icon: label left, value pushed to the trailing edge.
    init(title: String, value: String) {
        self.icon = nil
        self.label = title
        self.value = value
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            if let icon {
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                        .fill(AppColors.primary.opacity(0.10))
                        .frame(width: 28, height: 28)
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppColors.primary)
                }
            }

            Text(label)
                .font(.subheadline)
                .foregroundStyle(icon != nil ? AppColors.secondaryText : .secondary)
                .frame(width: icon != nil ? 105 : nil, alignment: .leading)

            if icon == nil {
                Spacer()
            }

            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(icon != nil ? AppColors.primaryText : .primary)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: icon != nil ? .infinity : nil, alignment: .trailing)

            if hasNavigation {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
        .padding(.horizontal, icon != nil ? AppSpacing.cardPadding : 0)
        .padding(.vertical, icon != nil ? 11 : 2)
    }
}
