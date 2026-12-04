//
//  BarcodeCaptureController.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.10.2026.
//

import AVFoundation
import UIKit
import Observation

/// Controller managing the AVFoundation camera capture session and barcode detection pipeline.
/// Session configuration and device mutations are performed on a dedicated serial background queue.
/// UI-facing states are published on the main thread for SwiftUI observation.
@Observable
final class BarcodeCaptureController: NSObject {
    // MARK: - Published UI State (updated on Main thread)

    var isSessionRunning = false
    var hasTorch = false
    var isTorchOn = false
    var isTorchAvailable = false
    var isInterrupted = false

    // MARK: - Barcode Callback & Detection State

    var onBarcodeDetected: ((String) -> Void)?
    var isDetectionEnabled = true

    // MARK: - Session & Device Components

    let captureSession = AVCaptureSession()
    let metadataOutput = AVCaptureMetadataOutput()
    var videoDeviceInput: AVCaptureDeviceInput?
    var videoDevice: AVCaptureDevice?
    var torchObservation: NSKeyValueObservation?

    // MARK: - Queues & Internal State

    let sessionQueue = DispatchQueue(label: "com.kitaplarim.barcodeCaptureSessionQueue", qos: .userInitiated)
    var isConfigured = false
    var isRunningRequested = false

    // Cached layout geometry for rectOfInterest calculation
    weak var currentPreviewLayer: AVCaptureVideoPreviewLayer?
    var currentViewfinderRect: CGRect?

    override init() {
        super.init()
        setupNotificationObservers()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        torchObservation?.invalidate()
        let session = captureSession
        let device = videoDevice
        sessionQueue.async {
            if let device, device.hasTorch, device.torchMode == .on {
                try? device.lockForConfiguration()
                device.torchMode = .off
                device.unlockForConfiguration()
            }
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

    // MARK: - Public Camera Availability Check

    static var isCameraAvailable: Bool {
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
        return !discoverySession.devices.isEmpty
    }

    // MARK: - Session Lifecycle

    func startSession() {
        isRunningRequested = true
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.isConfigured {
                self.configureSession()
            }
            guard !self.captureSession.isRunning else {
                DispatchQueue.main.async {
                    self.isSessionRunning = true
                    self.applyRectOfInterest()
                }
                return
            }
            self.captureSession.startRunning()
            let running = self.captureSession.isRunning
            DispatchQueue.main.async {
                self.isSessionRunning = running
                self.applyRectOfInterest()
            }
        }
    }

    func stopSession() {
        isRunningRequested = false
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.turnOffTorchLocked()
            guard self.captureSession.isRunning else {
                DispatchQueue.main.async {
                    self.isSessionRunning = false
                }
                return
            }
            self.captureSession.stopRunning()
            DispatchQueue.main.async {
                self.isSessionRunning = false
            }
        }
    }

    // MARK: - Torch Control

    func setTorch(on: Bool) {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard let device = self.videoDevice, device.hasTorch else {
                DispatchQueue.main.async {
                    self.isTorchOn = false
                }
                return
            }

            do {
                try device.lockForConfiguration()
                defer { device.unlockForConfiguration() }

                if on && device.isTorchAvailable {
                    try device.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel)
                } else {
                    device.torchMode = .off
                }

                let actualTorchOn = device.torchMode == .on
                DispatchQueue.main.async {
                    self.isTorchOn = actualTorchOn
                }
            } catch {
                AppLog.scanner.error("Torch error: \(error.localizedDescription, privacy: .public)")
                let actualTorchOn = device.torchMode == .on
                DispatchQueue.main.async {
                    self.isTorchOn = actualTorchOn
                }
            }
        }
    }

    func toggleTorch() {
        setTorch(on: !isTorchOn)
    }

    func turnOffTorchLocked() {
        guard let device = videoDevice, device.hasTorch, device.torchMode == .on else {
            DispatchQueue.main.async { [weak self] in
                self?.isTorchOn = false
            }
            return
        }

        do {
            try device.lockForConfiguration()
            device.torchMode = .off
            device.unlockForConfiguration()
        } catch {
            AppLog.scanner.error("Torch off error: \(error.localizedDescription, privacy: .public)")
        }

        DispatchQueue.main.async { [weak self] in
            self?.isTorchOn = false
        }
    }
}

// MARK: - AVCaptureMetadataOutputObjectsDelegate

extension BarcodeCaptureController: AVCaptureMetadataOutputObjectsDelegate {
    /// Forwards the first detected EAN-13 value to `onBarcodeDetected` on the main thread when detection is enabled.
    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard let metadataObject = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              metadataObject.type == .ean13,
              let stringValue = metadataObject.stringValue,
              !stringValue.isEmpty else {
            return
        }

        DispatchQueue.main.async { [weak self] in
            guard let self, self.isDetectionEnabled else { return }
            self.onBarcodeDetected?(stringValue)
        }
    }
}
