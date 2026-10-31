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
final class BarcodeCaptureController: NSObject, AVCaptureMetadataOutputObjectsDelegate {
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
    private let metadataOutput = AVCaptureMetadataOutput()
    private var videoDeviceInput: AVCaptureDeviceInput?
    private var videoDevice: AVCaptureDevice?
    private var torchObservation: NSKeyValueObservation?

    // MARK: - Queues & Internal State

    private let sessionQueue = DispatchQueue(label: "com.kitaplarim.barcodeCaptureSessionQueue", qos: .userInitiated)
    private var isConfigured = false
    private var isRunningRequested = false

    // Cached layout geometry for rectOfInterest calculation
    private weak var currentPreviewLayer: AVCaptureVideoPreviewLayer?
    private var currentViewfinderRect: CGRect?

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
                #if DEBUG
                print("⚠️ [BarcodeCaptureController] Torch error: \(error)")
                #endif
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

    private func turnOffTorchLocked() {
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
            #if DEBUG
            print("⚠️ [BarcodeCaptureController] Torch off error: \(error)")
            #endif
        }

        DispatchQueue.main.async { [weak self] in
            self?.isTorchOn = false
        }
    }

    // MARK: - Viewfinder Rect of Interest

    /// Updates the metadata output rect of interest corresponding to the given viewfinder rect in preview layer coordinates.
    /// Replaces manual bounding box checks by filtering barcodes at the AVFoundation output level.
    func updateRectOfInterest(viewfinderRect: CGRect, in previewLayer: AVCaptureVideoPreviewLayer) {
        self.currentViewfinderRect = viewfinderRect
        self.currentPreviewLayer = previewLayer
        applyRectOfInterest()
    }

    private func applyRectOfInterest() {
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

    private func configureSession() {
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

        // Back camera chosen via DiscoverySession order [.builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera]
        // Virtual devices provide automatic macro switching on supported Pro models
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
            #if DEBUG
            print("⚠️ [BarcodeCaptureController] No back camera available")
            #endif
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
            #if DEBUG
            print("⚠️ [BarcodeCaptureController] Failed to create video input: \(error)")
            #endif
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
            // Pro devices with 150-200mm minimum focus distance need zoom so close barcodes focus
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
            #if DEBUG
            print("⚠️ [BarcodeCaptureController] Failed to configure device optics: \(error)")
            #endif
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

    private func setupTorchObservation(for device: AVCaptureDevice) {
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

    // MARK: - Notifications

    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(sessionWasInterrupted),
            name: AVCaptureSession.wasInterruptedNotification,
            object: captureSession
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(sessionInterruptionEnded),
            name: AVCaptureSession.interruptionEndedNotification,
            object: captureSession
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(sessionRuntimeError),
            name: AVCaptureSession.runtimeErrorNotification,
            object: captureSession
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    @objc private func sessionWasInterrupted(notification: Notification) {
        sessionQueue.async { [weak self] in
            self?.turnOffTorchLocked()
        }
        DispatchQueue.main.async { [weak self] in
            self?.isInterrupted = true
            self?.isTorchOn = false
        }
    }

    @objc private func sessionInterruptionEnded(notification: Notification) {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.isRunningRequested && !self.captureSession.isRunning {
                self.captureSession.startRunning()
            }
            let running = self.captureSession.isRunning
            DispatchQueue.main.async {
                self.isInterrupted = false
                self.isSessionRunning = running
                self.applyRectOfInterest()
            }
        }
    }

    @objc private func sessionRuntimeError(notification: Notification) {
        guard let error = notification.userInfo?[AVCaptureSessionErrorKey] as? AVError else { return }
        #if DEBUG
        print("⚠️ [BarcodeCaptureController] Session runtime error: \(error)")
        #endif
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.isRunningRequested && !self.captureSession.isRunning {
                self.captureSession.startRunning()
                let running = self.captureSession.isRunning
                DispatchQueue.main.async {
                    self.isSessionRunning = running
                    self.applyRectOfInterest()
                }
            }
        }
    }

    @objc private func appDidEnterBackground() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.turnOffTorchLocked()
            if self.captureSession.isRunning {
                self.captureSession.stopRunning()
            }
            DispatchQueue.main.async {
                self.isSessionRunning = false
            }
        }
    }

    @objc private func appWillEnterForeground() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.isRunningRequested && !self.captureSession.isRunning {
                self.captureSession.startRunning()
                let running = self.captureSession.isRunning
                DispatchQueue.main.async {
                    self.isSessionRunning = running
                    self.applyRectOfInterest()
                }
            }
        }
    }

    // MARK: - AVCaptureMetadataOutputObjectsDelegate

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
