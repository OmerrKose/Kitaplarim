//
//  ShareCardHelper.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

// MARK: - Image Rendering Helper
enum ShareCardHelper {
    @MainActor
    static func render<Content: View>(content: Content, scale: CGFloat = 3.0) -> UIImage? {
        let renderer = ImageRenderer(content: content)
        renderer.scale = scale
        return renderer.uiImage
    }
}

// MARK: - Reusable Share Card Action Buttons
struct ShareCardActionButtons: View {
    let image: UIImage?
    let previewTitle: String
    var shareDeepLinkText: String? = nil
    @Binding var toast: ToastMessage?
    @Binding var showPhotoDeniedAlert: Bool

    var body: some View {
        HStack(spacing: 10) {
            if let image {
                ShareLink(
                    item: Image(uiImage: image),
                    preview: SharePreview(previewTitle, image: Image(uiImage: image))
                ) {
                    VStack(spacing: 4) {
                        Image(systemName: "sparkles.rectangle.stack")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Hikaye")
                            .font(.caption.bold())
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.accent)

                Button {
                    PhotoPermissionHelper.saveImageToPhotos(image, onPermissionDenied: {
                        showPhotoDeniedAlert = true
                    }) { success, error in
                        if success {
                            toast = ToastMessage(message: "Görsel Galeriye Kaydedildi!", type: .success)
                            HapticManager.notification(.success)
                        } else if let err = error {
                            toast = ToastMessage(message: "Kayıt başarısız: \(err.localizedDescription)", type: .error)
                        }
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "arrow.down.to.line")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Kaydet")
                            .font(.caption.bold())
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                }
                .buttonStyle(.bordered)
                .tint(.primary)
            }

            if let shareDeepLinkText {
                ShareLink(item: shareDeepLinkText) {
                    VStack(spacing: 4) {
                        Image(systemName: "link")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Bağlantı")
                            .font(.caption.bold())
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                }
                .buttonStyle(.bordered)
                .tint(AppColors.accent)
            }
        }
    }
}
