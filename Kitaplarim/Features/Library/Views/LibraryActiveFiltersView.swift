//
//  LibraryActiveFiltersView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct LibraryActiveFiltersView: View {
    @Binding var selectedStatus: ReadingStatus?
    @Binding var showOnlyLoaned: Bool

    var body: some View {
        HStack(spacing: 8) {
            if let status = selectedStatus {
                Button {
                    withAnimation(AppAnimation.springSnappy) {
                        selectedStatus = nil
                    }
                    HapticManager.selection()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: status.icon)
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(status.color)
                        Text(status.localizedKey)
                            .font(AppTypography.captionBold)
                        Image(systemName: "xmark.circle.fill")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppColors.card)
                    .foregroundStyle(AppColors.textPrimary)
                    .clipShape(Capsule())
                    .appCapsuleBorder()
                }
                .buttonStyle(.plain)
            }
            if showOnlyLoaned {
                Button {
                    withAnimation(AppAnimation.springSnappy) {
                        showOnlyLoaned = false
                    }
                    HapticManager.selection()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.primary)
                        Text("Ödünçte")
                            .font(AppTypography.captionBold)
                        Image(systemName: "xmark.circle.fill")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppColors.card)
                    .foregroundStyle(AppColors.textPrimary)
                    .clipShape(Capsule())
                    .appCapsuleBorder()
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .padding(.horizontal, AppSpacing.md)
    }
}
