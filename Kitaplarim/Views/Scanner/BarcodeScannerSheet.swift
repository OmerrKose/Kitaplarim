//
//  BarcodeScannerSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI
import VisionKit

struct BarcodeScannerSheet: View {
    let viewModel: ScannerViewModel
    @Binding var isScanning: Bool
    let onShowScannedList: () -> Void
    var onDismiss: (() -> Void)? = nil

    var body: some View {
        if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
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
                .tint(AppColors.primary)
            }
            .padding(AppSpacing.lg)
        }
    }
}

extension View {
    func barcodeScannerSheet(
        isPresented: Binding<Bool>,
        viewModel: ScannerViewModel,
        onShowScannedList: @escaping () -> Void,
        onDismiss: (() -> Void)? = nil
    ) -> some View {
        sheet(isPresented: isPresented) {
            BarcodeScannerSheet(
                viewModel: viewModel,
                isScanning: isPresented,
                onShowScannedList: onShowScannedList,
                onDismiss: onDismiss
            )
        }
    }
}
