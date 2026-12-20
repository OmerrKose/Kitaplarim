//
//  CSVImportPreviewSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct CSVImportPreviewSheet: View {
    let preview: CSVImportPreviewResponse
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Step Indicator (T-26 B8)
                HStack {
                    Text("Adım 2 / 2 · İçe Aktarma Önizlemesi")
                        .font(AppTypography.captionBold)
                        .foregroundStyle(AppColors.textSecondary)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top, AppSpacing.sm)

                // Summary stat cards
                HStack(spacing: AppSpacing.sm) {
                    statCard(
                        count: preview.newCount,
                        label: "yeni",
                        icon: "plus.circle.fill",
                        color: AppColors.statusRead
                    )
                    statCard(
                        count: preview.existingCount,
                        label: "zaten var",
                        icon: "arrow.triangle.2.circlepath",
                        color: AppColors.statusReading
                    )
                    statCard(
                        count: preview.invalidCount,
                        label: "hatalı satır",
                        icon: "exclamationmark.triangle.fill",
                        color: AppColors.textSecondary
                    )
                }
                .padding()

                Divider()

                if preview.newBooks.isEmpty {
                    VStack(spacing: AppSpacing.md) {
                        Spacer()
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(AppColors.primary)
                        Text("İçe aktarılacak yeni kitap bulunamadı.")
                            .font(AppTypography.headline)
                        Text(preview.existingCount > 0 ? "Tüm kitaplar zaten kütüphanenizde mevcut." : "Dosyada aktarılabilir kitap bulunamadı.")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Spacer()
                    }
                } else {
                    List {
                        Section("Eklenecek Kitaplar (\(preview.newCount))") {
                            ForEach(preview.newBooks) { record in
                                HStack(spacing: AppSpacing.sm) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(record.title)
                                            .font(AppTypography.headline)
                                            .lineLimit(2)
                                        if !record.authors.isEmpty {
                                            Text(record.authors.joined(separator: ", "))
                                                .font(AppTypography.caption)
                                                .foregroundStyle(AppColors.textSecondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    ReadingStatusBadge(status: record.status)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }

                // Action Bar
                VStack(spacing: AppSpacing.xs) {
                    if preview.newCount == 0 {
                        Text("Dosyadaki tüm kitaplar zaten kitaplığında bulunuyor.")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    Button {
                        onConfirm()
                    } label: {
                        Text(preview.newCount > 0 ? "\(preview.newCount) Kitabı İçe Aktar" : "Tamam")
                            .font(AppTypography.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.primaryFill)
                    .disabled(preview.newCount == 0)
                }
                .padding()
                .background(.ultraThinMaterial)
            }
            .navigationTitle("İçe Aktarım Önizlemesi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") {
                        onCancel()
                    }
                }
            }
        }
    }

    private func statCard(count: Int, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text("\(count)")
                .font(AppTypography.title3)
                .foregroundStyle(AppColors.textPrimary)
            Text(label)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(color.opacity(0.1))
        )
    }
}
