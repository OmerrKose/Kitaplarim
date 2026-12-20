//
//  BookFormCoverHeaderSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import SwiftUI
import PhotosUI

struct BookFormCoverHeaderSection: View {
    @Bindable var viewModel: BookFormViewModel
    var showTitleRequiredHint: Bool = false

    var body: some View {
        Section {
            VStack(spacing: 14) {
                // Centered Hero Cover with Spine Effect & soft shadow
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                        .fill(AppColors.primary.opacity(0.10))
                        .frame(width: 138, height: 202)
                        .blur(radius: 14)
                        .offset(y: 6)

                    BookCoverView(
                        imageData: viewModel.coverImageData,
                        thumbnailURL: viewModel.initialThumbnailURL,
                        width: 130,
                        height: 195,
                        cornerRadius: AppRadius.cover,
                        shadowRadius: 10,
                        shadowY: 5,
                        statusRibbon: viewModel.status
                    )
                }
                .padding(.top, 4)

                // Photo actions
                let hasCover = viewModel.coverImageData != nil
                HStack(spacing: 12) {
                    PhotosPicker(selection: $viewModel.selectedPhoto, matching: .images) {
                        Label(
                            hasCover ? "Kapağı Değiştir" : "Kapak Ekle",
                            systemImage: "photo.on.rectangle.angled"
                        )
                        .font(AppTypography.subheadlineBold)
                    }
                    .buttonStyle(.bordered)
                    .tint(AppColors.accent)

                    if viewModel.coverImageData != nil {
                        Button(role: .destructive) {
                            viewModel.coverImageData = nil
                            viewModel.selectedPhoto = nil
                        } label: {
                            Label("Kaldır", systemImage: "trash")
                                .font(AppTypography.subheadline)
                        }
                        .buttonStyle(.bordered)
                    }
                }

                // Serif Title Field styled like detail header (A7 visible label + A6 inline validation)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Kitap Adı")
                        .font(AppTypography.captionBold)
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.horizontal, 4)

                    TextField("Kitap Başlığı", text: $viewModel.title, axis: .vertical)
                        .font(AppTypography.display)
                        .multilineTextAlignment(.center)
                        .lineLimit(1...3)
                        .foregroundStyle(AppColors.primaryText)
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                                .fill(AppColors.secondarySurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                                .strokeBorder(
                                    showTitleRequiredHint && !viewModel.canSave ? AppColors.destructive : AppColors.border,
                                    lineWidth: showTitleRequiredHint && !viewModel.canSave ? 1.25 : 0.75
                                )
                        )

                    if showTitleRequiredHint && !viewModel.canSave {
                        Text("Kaydetmek için kitap adı gerekli.")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.destructive)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }
}
