//
//  BarcodeScannerSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI
import AVFoundation

struct BarcodeScannerSheet: View {
    let viewModel: ScannerViewModel
    @Binding var isScanning: Bool
    let onShowScannedList: () -> Void
    var onDismiss: (() -> Void)? = nil

    @State private var authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

    private var isCameraAvailable: Bool {
        BarcodeCaptureController.isCameraAvailable
    }

    private var isSupported: Bool {
        isCameraAvailable && (authorizationStatus == .authorized || authorizationStatus == .notDetermined)
    }

    var body: some View {
        if isSupported {
            ScannerSheetView(
                viewModel: viewModel,
                isScanning: $isScanning,
                onShowScannedList: onShowScannedList,
                onDismiss: {
                    if let onDismiss {
                        onDismiss()
                    } else {
                        isScanning = false
                    }
                }
            )
            .onAppear {
                checkCameraPermission()
            }
        } else {
            VStack(spacing: AppSpacing.md) {
                Text("Kamera erişimi mevcut değil veya desteklenmiyor.")
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                Button("Kapat") {
                    if let onDismiss {
                        onDismiss()
                    } else {
                        isScanning = false
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.primaryFill)
            }
            .padding(AppSpacing.lg)
            .onAppear {
                checkCameraPermission()
            }
        }
    }

    private func checkCameraPermission() {
        if authorizationStatus == .notDetermined {
            CameraPermissionHelper.requestCameraAccess {
                authorizationStatus = .authorized
            } onDenied: {
                authorizationStatus = .denied
            }
        } else {
            authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
        }
    }
}

extension View {
    func barcodeScannerSheet(
        isPresented: Binding<Bool>,
        viewModel: ScannerViewModel,
        onShowScannedList: @escaping () -> Void,
        onDismiss: (() -> Void)? = nil,
        onSheetDismiss: (() -> Void)? = nil
    ) -> some View {
        sheet(isPresented: isPresented, onDismiss: onSheetDismiss) {
            BarcodeScannerSheet(
                viewModel: viewModel,
                isScanning: isPresented,
                onShowScannedList: onShowScannedList,
                onDismiss: onDismiss
            )
        }
    }
}
