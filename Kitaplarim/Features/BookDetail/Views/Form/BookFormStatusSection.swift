//
//  BookFormStatusSection.swift
//  Kitaplarim
//
//  Reading status grid picker section for BookFormView.
//

import SwiftUI

struct BookFormStatusSection: View {
    @Bindable var viewModel: BookFormViewModel

    var body: some View {
        Section {
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                ForEach(ReadingStatus.allCases) { s in
                    let isSelected = viewModel.status == s
                    Button {
                        viewModel.status = s
                        HapticManager.selection()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: s.icon)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(isSelected ? s.color : AppColors.textTertiary)

                            Text(s.localizedKey)
                                .font(AppTypography.subheadlineBold)
                                .foregroundStyle(isSelected ? AppColors.textPrimary : AppColors.textSecondary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                                .multilineTextAlignment(.leading)

                            Spacer(minLength: 0)

                            if isSelected {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(s.color)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                                .fill(isSelected ? s.color.opacity(0.12) : AppColors.secondarySurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                                .strokeBorder(
                                    isSelected ? s.color : AppColors.border,
                                    lineWidth: isSelected ? 1.5 : 0.75
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(s.localizedTitle)
                    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                }
            }
            .padding(.vertical, 4)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        } header: {
            Text("Okuma Durumu")
                .font(.system(.headline, design: .serif).weight(.semibold))
                .foregroundStyle(AppColors.primaryText)
                .textCase(nil)
        }
    }
}
