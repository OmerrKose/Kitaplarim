//
//  BarcodeCaptureController+Lifecycle.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import AVFoundation
import UIKit

extension BarcodeCaptureController {

    /// Registers for capture session interruption/error and app background/foreground notifications.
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

    /// Turns the torch off and flags the session as interrupted.
    @objc func sessionWasInterrupted(notification: Notification) {
        sessionQueue.async { [weak self] in
            self?.turnOffTorchLocked()
        }
        DispatchQueue.main.async { [weak self] in
            self?.isInterrupted = true
            self?.isTorchOn = false
        }
    }

    /// Restarts the session if still requested and reapplies the rect of interest.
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

    /// Logs the runtime error and restarts the session if it should be running.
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

    /// Turns the torch off and stops the session when the app goes to background.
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

    /// Restarts the session on foreground if it was requested.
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
