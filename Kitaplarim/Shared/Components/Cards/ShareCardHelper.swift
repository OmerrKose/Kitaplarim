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
    var image: UIImage? = nil
    var previewTitle: String = ""
    var shareDeepLinkText: String? = nil
    @Binding var toast: ToastMessage?
    @Binding var showPhotoDeniedAlert: Bool
    var onRenderImage: (() -> UIImage?)? = nil

    @State private var isSharing = false
    @State private var isSaving = false
    @State private var shareSheetItem: UIImage?
    @State private var showShareSheet = false

    private var isRendering: Bool {
        isSharing || isSaving
    }

    var body: some View {
        HStack(spacing: 10) {
            Button {
                isSharing = true
                Task { @MainActor in
                    await Task.yield()
                    if let img = image ?? onRenderImage?() {
                        shareSheetItem = img
                        showShareSheet = true
                    } else {
                        toast = ToastMessage(message: "Görsel oluşturulamadı", type: .error)
                    }
                    isSharing = false
                }
            } label: {
                VStack(spacing: 4) {
                    if isSharing {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.white)
                    } else {
                        Image(systemName: "sparkles.rectangle.stack")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Hikaye")
                            .font(.caption.bold())
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.primaryFill)
            .disabled(isRendering)

            Button {
                isSaving = true
                Task { @MainActor in
                    await Task.yield()
                    guard let img = image ?? onRenderImage?() else {
                        toast = ToastMessage(message: "Görsel oluşturulamadı", type: .error)
                        isSaving = false
                        return
                    }
                    PhotoPermissionHelper.saveImageToPhotos(img, onPermissionDenied: {
                        showPhotoDeniedAlert = true
                        isSaving = false
                    }) { success, error in
                        isSaving = false
                        if success {
                            toast = ToastMessage(message: "Görsel Galeriye Kaydedildi!", type: .success)
                            HapticManager.notification(.success)
                        } else if let err = error {
                            toast = ToastMessage(message: "Kayıt başarısız: \(err.localizedDescription)", type: .error)
                        }
                    }
                }
            } label: {
                VStack(spacing: 4) {
                    if isSaving {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "arrow.down.to.line")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Kaydet")
                            .font(.caption.bold())
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
            }
            .buttonStyle(.bordered)
            .tint(.primary)
            .disabled(isRendering)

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
                .disabled(isRendering)
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let shareSheetItem {
                ShareActivityView(activityItems: [shareSheetItem])
            }
        }
    }
}
