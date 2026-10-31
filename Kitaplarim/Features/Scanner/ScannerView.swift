//
//  ScannerView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import AVFoundation
import AudioToolbox

/// Camera-based barcode scanner view for continuous batch scanning.
/// Hosts an AVCaptureVideoPreviewLayer connected to BarcodeCaptureController.
/// Scanned ISBNs are sent to ScannerViewModel for lookup.
struct ScannerView: UIViewRepresentable {
    let controller: BarcodeCaptureController
    let viewModel: ScannerViewModel
    @Binding var isScanning: Bool
    @AppStorage("scannerBeepEnabled") private var scannerBeepEnabled: Bool = true

    init(
        controller: BarcodeCaptureController,
        viewModel: ScannerViewModel,
        isScanning: Binding<Bool>
    ) {
        self.controller = controller
        self.viewModel = viewModel
        self._isScanning = isScanning
    }

    /// Convenience initializer maintaining compatibility with call sites that don't supply a controller
    init(
        viewModel: ScannerViewModel,
        isScanning: Binding<Bool>
    ) {
        self.init(controller: BarcodeCaptureController(), viewModel: viewModel, isScanning: isScanning)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> CameraPreviewView {
        let view = CameraPreviewView()
        view.videoPreviewLayer.session = controller.captureSession
        view.videoPreviewLayer.videoGravity = .resizeAspectFill

        view.onLayout = { [weak controller] bounds, previewLayer in
            guard bounds.width > 0, bounds.height > 0 else { return }
            let viewfinderWidth: CGFloat = 280
            let viewfinderHeight: CGFloat = 180
            let viewfinderRect = CGRect(
                x: (bounds.width - viewfinderWidth) / 2,
                y: (bounds.height - viewfinderHeight) / 2,
                width: viewfinderWidth,
                height: viewfinderHeight
            )
            controller?.updateRectOfInterest(viewfinderRect: viewfinderRect, in: previewLayer)
        }

        context.coordinator.setup(with: controller)
        return view
    }

    func updateUIView(_ uiView: CameraPreviewView, context: Context) {
        context.coordinator.parent = self
        controller.isDetectionEnabled = isScanning
    }

    /// Coordinator handling barcode detection events and duplicate suppression
    class Coordinator: NSObject {
        var parent: ScannerView

        /// Tracks ISBNs scanned in the current session to prevent duplicate processing
        private var recentlyScanned: Set<String> = []

        init(_ parent: ScannerView) {
            self.parent = parent
        }

        func setup(with controller: BarcodeCaptureController) {
            controller.onBarcodeDetected = { [weak self] isbn in
                self?.handleBarcode(isbn)
            }
        }

        private func handleBarcode(_ isbn: String) {
            guard parent.isScanning else { return }
            guard !recentlyScanned.contains(isbn) else { return }

            recentlyScanned.insert(isbn)
            HapticManager.impact(.light)
            if parent.scannerBeepEnabled {
                AudioServicesPlaySystemSound(1057)
            }
            parent.viewModel.addScannedISBN(isbn)

            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(1.5))
                self?.recentlyScanned.remove(isbn)
            }
        }
    }
}

/// UIView subclass backed by an AVCaptureVideoPreviewLayer
final class CameraPreviewView: UIView {
    var onLayout: ((CGRect, AVCaptureVideoPreviewLayer) -> Void)?

    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if let connection = videoPreviewLayer.connection, connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
        onLayout?(bounds, videoPreviewLayer)
    }
}
