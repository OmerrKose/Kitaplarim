//
//  BarcodeCaptureController+Delegate.swift
//  Kitaplarim
//
//  AVCaptureMetadataOutputObjectsDelegate implementation for barcode detection.
//

import AVFoundation

extension BarcodeCaptureController: AVCaptureMetadataOutputObjectsDelegate {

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
