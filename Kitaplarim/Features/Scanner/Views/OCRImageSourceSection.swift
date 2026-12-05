//
//  OCRImageSourceSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import SwiftUI
import PhotosUI

struct OCRImageSourceSection: View {
    @Binding var photoItem: PhotosPickerItem?
    @Binding var selectedImage: UIImage?
    let isProcessing: Bool
    let errorMessage: String?
    let onCameraTapped: () -> Void

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            // MARK: - Action Buttons (Görüntü Kaynağı)
            VStack(spacing: AppSpacing.sm) {
                Text("Metin Tarama Yöntemi")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)

                HStack(spacing: AppSpacing.md) {
                    // PhotosPicker Option Card
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(AppColors.primary.opacity(0.12))
                                    .frame(width: 44, height: 44)
                                Image(systemName: "photo.stack.fill")
                                    .font(.title3)
                                    .foregroundStyle(AppColors.primary)
                            }

                            Text("Fotoğraf Seç")
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)

                            Text("Galeriden tarama")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                                .fill(AppColors.secondarySurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                                .stroke(Color(.separator).opacity(0.4), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    // Camera Option Card
                    Button(action: onCameraTapped) {
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(AppColors.primary.opacity(0.12))
                                    .frame(width: 44, height: 44)
                                Image(systemName: "camera.viewfinder")
                                    .font(.title3)
                                    .foregroundStyle(AppColors.primary)
                            }

                            Text("Kamera ile Tara")
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)

                            Text("Anında fotoğrafla")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                                .fill(AppColors.secondarySurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                                .stroke(Color(.separator).opacity(0.4), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // MARK: - Processing Indicator & Errors
            if isProcessing {
                HStack(spacing: 12) {
                    ProgressView()
                        .tint(AppColors.primary)
                    Text("Görüntüdeki metin taranıyor...")
                        .font(.subheadline.bold())
                        .foregroundStyle(AppColors.primary)
                }
                .frame(maxWidth: .infinity)
                .padding(AppSpacing.md)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                        .fill(AppColors.primary.opacity(0.08))
                )
            }

            if let error = errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                    Text(error)
                        .font(.caption.bold())
                        .foregroundStyle(.red)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(AppSpacing.md)
                .background(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous).fill(AppColors.destructive.opacity(0.08)))
            }

            // MARK: - Image Preview
            if let image = selectedImage {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Seçilen Görüntü")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxHeight: 180)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))

                        Button {
                            withAnimation {
                                selectedImage = nil
                                photoItem = nil
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .background(Circle().fill(Color.black.opacity(0.6)))
                        }
                        .padding(8)
                    }
                }
            }
        }
    }
}
