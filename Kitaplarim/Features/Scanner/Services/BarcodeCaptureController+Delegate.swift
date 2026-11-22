//
//  BarcodeCaptureController+Delegate.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import AVFoundation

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
