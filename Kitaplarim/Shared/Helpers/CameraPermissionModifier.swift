//
//  CameraPermissionModifier.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import SwiftUI
import AVFoundation

enum CameraPermissionHelper {
    /// Checks camera permission status and requests it if not determined yet.
    static func requestCameraAccess(
        onAuthorized: @escaping () -> Void,
        onDenied: @escaping () -> Void
    ) {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            onAuthorized()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        onAuthorized()
                    } else {
                        onDenied()
                    }
                }
            }
        case .denied, .restricted:
            onDenied()
        @unknown default:
            onAuthorized()
        }
    }
}

struct CameraPermissionAlertModifier: ViewModifier {
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        content
            .alert("Kamera Erişimi Gerekli", isPresented: $isPresented) {
                Button("Ayarları Aç") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("İptal", role: .cancel) { }
            } message: {
                Text("Barkod taramak veya kitap kapağını fotoğraflamak için kamera erişimi gereklidir. Lütfen Ayarlar > Kitaplarım bölümünden kamerayı etkinleştirin.")
            }
    }
}

extension View {
    /// Attaches the standard camera access denied alert to any view
    func cameraPermissionAlert(isPresented: Binding<Bool>) -> some View {
        self.modifier(CameraPermissionAlertModifier(isPresented: isPresented))
    }
}
