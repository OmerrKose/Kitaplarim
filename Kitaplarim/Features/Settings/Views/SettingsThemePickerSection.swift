//
//  SettingsThemePickerSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

struct SettingsThemePickerSection: View {
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @Binding var showCustomizeDashboard: Bool

    var body: some View {
        Section("Görünüm") {
            VStack(alignment: .leading, spacing: 10) {
                Label("Tema", systemImage: "paintbrush.fill").font(.body)
                HStack(spacing: 10) {
                    themeOption(id: "system", icon: "sparkles",    label: "Sistem")
                    themeOption(id: "light",  icon: "sun.max",     label: "Açık")
                    themeOption(id: "dark",   icon: "moon.stars",  label: "Koyu")
                }
            }
            .padding(.vertical, 6)

            Button {
                showCustomizeDashboard = true
            } label: {
                HStack(spacing: AppSpacing.sm) {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(AppColors.primary)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ana Sayfayı Düzenle")
                            .fontWeight(.medium)
                            .foregroundStyle(AppColors.textPrimary)
                        Text("Bölüm sıralaması, görünürlük ve başlık")
                            .font(.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(AppTypography.captionSmall)
                        .foregroundStyle(AppColors.textTertiary)
                }
                .padding(.vertical, 2)
            }
            .buttonStyle(.plain)
        }
    }

    /// Selectable theme tile that writes its id to `appColorScheme`.
    @ViewBuilder
    private func themeOption(id: String, icon: String, label: String) -> some View {
        let isSelected = colorSchemeRaw == id
        Button {
            withAnimation(AppAnimation.easeOut) {
                colorSchemeRaw = id
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(isSelected ? AppColors.onPrimaryFill : AppColors.primaryText)
                Text(label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isSelected ? AppColors.onPrimaryFill : AppColors.secondaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? AppColors.primaryFill : AppColors.secondarySurface)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                    .stroke(isSelected ? Color.clear : AppColors.separator.opacity(0.35), lineWidth: 0.5)
            )
        }
        .buttonStyle(CardPressButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
