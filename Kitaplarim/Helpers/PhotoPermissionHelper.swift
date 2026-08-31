//
//  PhotoPermissionHelper.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import Photos

enum PhotoPermissionHelper {
    /// Checks photo library save access and requests it if not determined yet.
    static func saveImageToPhotos(_ image: UIImage, onPermissionDenied: @escaping () -> Void, completion: @escaping (Bool, Error?) -> Void) {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        switch status {
        case .authorized, .limited:
            performSave(image, completion: completion)
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { newStatus in
                DispatchQueue.main.async {
                    if newStatus == .authorized || newStatus == .limited {
                        performSave(image, completion: completion)
                    } else {
                        onPermissionDenied()
                        completion(false, nil)
                    }
                }
            }
        case .denied, .restricted:
            onPermissionDenied()
            completion(false, nil)
        @unknown default:
            onPermissionDenied()
            completion(false, nil)
        }
    }

    private static func performSave(_ image: UIImage, completion: @escaping (Bool, Error?) -> Void) {
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }) { success, error in
            DispatchQueue.main.async {
                completion(success, error)
            }
        }
    }
}

struct PhotoPermissionAlertModifier: ViewModifier {
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        content
            .alert("Fotoğraflara Erişim İzni Gerekli", isPresented: $isPresented) {
                Button("Ayarları Aç") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("İptal", role: .cancel) { }
            } message: {
                Text("Görseli fotoğraf galerinize kaydedebilmek için lütfen Ayarlar > Kitaplarım bölümünden Fotoğraflara Ekleme iznini etkinleştirin.")
            }
    }
}

extension View {
    /// Attaches the standard photo save permission denied alert to any view
    func photoPermissionAlert(isPresented: Binding<Bool>) -> some View {
        self.modifier(PhotoPermissionAlertModifier(isPresented: isPresented))
    }
}
