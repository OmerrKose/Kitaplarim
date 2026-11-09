//
//  BarcodeCaptureController+Lifecycle.swift
//  Kitaplarim
//
//  Notification observers and handlers for capture session interruptions, runtime errors, and app lifecycle.
//

import AVFoundation
import UIKit

extension BarcodeCaptureController {

    func setupNotificationObservers() {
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

    @objc func sessionWasInterrupted(notification: Notification) {
        sessionQueue.async { [weak self] in
            self?.turnOffTorchLocked()
        }
        DispatchQueue.main.async { [weak self] in
            self?.isInterrupted = true
            self?.isTorchOn = false
        }
    }

    @objc func sessionInterruptionEnded(notification: Notification) {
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

    @objc func sessionRuntimeError(notification: Notification) {
        guard let error = notification.userInfo?[AVCaptureSessionErrorKey] as? AVError else { return }
        AppLog.scanner.error("Session runtime error: \(error.localizedDescription, privacy: .public)")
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

    @objc func appDidEnterBackground() {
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

    @objc func appWillEnterForeground() {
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
}
