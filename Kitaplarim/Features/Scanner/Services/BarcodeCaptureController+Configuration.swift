//
//  BarcodeCaptureController+Configuration.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import AVFoundation
import UIKit

extension BarcodeCaptureController {

    // MARK: - Viewfinder Rect of Interest

    /// Stores the viewfinder rect and restricts barcode detection to it at the AVFoundation output level.
    func updateRectOfInterest(viewfinderRect: CGRect, in previewLayer: AVCaptureVideoPreviewLayer) {
        self.currentViewfinderRect = viewfinderRect
        self.currentPreviewLayer = previewLayer
        applyRectOfInterest()
    }

    /// Converts the stored viewfinder rect to normalized metadata coordinates and applies it on the session queue.
    func applyRectOfInterest() {
        guard let previewLayer = currentPreviewLayer,
              previewLayer.bounds.width > 0, previewLayer.bounds.height > 0,
              let viewfinderRect = currentViewfinderRect else {
            return
        }

        // metadataOutputRectConverted(fromLayerRect:) converts layer coordinates to normalized metadata coordinates [0, 1]
        let convertedRect = previewLayer.metadataOutputRectConverted(fromLayerRect: viewfinderRect)

        guard convertedRect.origin.x.isFinite,
              convertedRect.origin.y.isFinite,
              convertedRect.size.width.isFinite,
              convertedRect.size.height.isFinite,
              convertedRect.size.width > 0,
              convertedRect.size.height > 0 else {
            return
        }

        let clampedX = max(0.0, min(1.0, convertedRect.origin.x))
        let clampedY = max(0.0, min(1.0, convertedRect.origin.y))
        let clampedW = max(0.0, min(1.0 - clampedX, convertedRect.size.width))
        let clampedH = max(0.0, min(1.0 - clampedY, convertedRect.size.height))
        let validRect = CGRect(x: clampedX, y: clampedY, width: clampedW, height: clampedH)

        guard validRect.width > 0, validRect.height > 0 else { return }

        sessionQueue.async { [weak self] in
            self?.metadataOutput.rectOfInterest = validRect
        }
    }

    // MARK: - Private Configuration

    /// One-time session setup: preset, back camera input, focus/zoom optics, EAN-13 metadata output and torch observation.
    func configureSession() {
        guard !isConfigured else { return }

        captureSession.beginConfiguration()
        defer {
            captureSession.commitConfiguration()
            isConfigured = true
        }

        // Preset: hd1920x1080 preferred for barcode sharpness, fallback to high
        if captureSession.canSetSessionPreset(.hd1920x1080) {
            captureSession.sessionPreset = .hd1920x1080
        } else {
            captureSession.sessionPreset = .high
        }

        // Back camera chosen via DiscoverySession order
        let discoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: [
                .builtInTripleCamera,
                .builtInDualWideCamera,
                .builtInDualCamera,
                .builtInWideAngleCamera
            ],
            mediaType: .video,
            position: .back
        )

        guard let device = discoverySession.devices.first ?? AVCaptureDevice.default(for: .video) else {
            AppLog.scanner.error("No back camera available")
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: device)
            if captureSession.canAddInput(input) {
                captureSession.addInput(input)
                self.videoDeviceInput = input
                self.videoDevice = device
            }
        } catch {
            AppLog.scanner.error("Failed to create video input: \(error.localizedDescription, privacy: .public)")
            return
        }

        // Configure device optics
        do {
            try device.lockForConfiguration()

            // Continuous autofocus + near autoFocusRangeRestriction
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            if device.isAutoFocusRangeRestrictionSupported {
                device.autoFocusRangeRestriction = .near
            }
            if device.isSmoothAutoFocusSupported {
                device.isSmoothAutoFocusEnabled = true
            }

            // Minimum focus distance zoom factor adjustment per Apple AVCamBarcode sample
            let minDistance = device.minimumFocusDistance
            if minDistance > 100 {
                let zoom = min(CGFloat(2.0), device.activeFormat.videoMaxZoomFactor)
                device.videoZoomFactor = max(1.0, zoom)
            } else if minDistance > 50 {
                let zoom = min(CGFloat(1.5), device.activeFormat.videoMaxZoomFactor)
                device.videoZoomFactor = max(1.0, zoom)
            }

            device.unlockForConfiguration()
        } catch {
            AppLog.scanner.error("Failed to configure device optics: \(error.localizedDescription, privacy: .public)")
        }

        // Setup metadata output for EAN-13 barcodes
        if captureSession.canAddOutput(metadataOutput) {
            captureSession.addOutput(metadataOutput)
            metadataOutput.setMetadataObjectsDelegate(self, queue: sessionQueue)
            if metadataOutput.availableMetadataObjectTypes.contains(.ean13) {
                metadataOutput.metadataObjectTypes = [.ean13]
            }
        }

        // Setup torch observation (for thermal/hardware changes)
        setupTorchObservation(for: device)
    }

    /// Observes torch availability (it changes with thermal state) and mirrors it to published state.
    func setupTorchObservation(for device: AVCaptureDevice) {
        torchObservation?.invalidate()
        torchObservation = device.observe(\.isTorchAvailable, options: [.initial, .new]) { [weak self] dev, _ in
            let available = dev.isTorchAvailable
            let has = dev.hasTorch
            let isModeOn = dev.torchMode == .on
            DispatchQueue.main.async {
                self?.hasTorch = has
                self?.isTorchAvailable = available
                if !available {
                    self?.isTorchOn = false
                } else {
                    self?.isTorchOn = isModeOn
                }
            }
        }
    }
}
