//
//  ScannerView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import Vision
import VisionKit

/// Camera-based barcode scanner for continuous batch scanning.
/// Uses VisionKit's DataScannerViewController to detect EAN-13 barcodes.
/// Scanned ISBNs are sent to the ScannerViewModel for lookup.
struct ScannerView: UIViewControllerRepresentable {
    /// The ViewModel that accumulates scanned books
    let viewModel: ScannerViewModel

    /// Controls whether the scanner is actively scanning
    @Binding var isScanning: Bool

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scannerViewController = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.ean13])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: false,
            isGuidanceEnabled: false,
            isHighlightingEnabled: false
        )
        scannerViewController.delegate = context.coordinator
        return scannerViewController
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        // Defer startScanning so it doesn't block the initial layout pass
        if isScanning && !context.coordinator.isStarted {
            context.coordinator.isStarted = true
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(150))
                guard isScanning else { return }
                try? uiViewController.startScanning()
            }
        } else if !isScanning && context.coordinator.isStarted {
            context.coordinator.isStarted = false
            uiViewController.stopScanning()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    /// Coordinator handling DataScannerViewController delegate callbacks
    class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var parent: ScannerView

        /// Tracks whether scanning has been started to avoid re-starting unnecessarily
        var isStarted = false

        /// Tracks ISBNs scanned in the current session to prevent duplicate processing
        private var recentlyScanned: Set<String> = []

        // Normalized viewfinder ROI (center of screen, matching 280×180 cutout on ~390×844 screen)
        // x: 0.5 ± 0.36 = [0.14, 0.86], y: 0.5 ± 0.107 = [0.393, 0.607]
        private let roiRect = CGRect(x: 0.14, y: 0.35, width: 0.72, height: 0.30)

        init(_ parent: ScannerView) {
            self.parent = parent
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            handleItem(item, in: dataScanner)
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard let item = addedItems.first else { return }
            handleItem(item, in: dataScanner)
        }

        /// Processes a recognized barcode item only if its center falls within the viewfinder ROI
        private func handleItem(_ item: RecognizedItem, in scanner: DataScannerViewController) {
            switch item {
            case .barcode(let code):
                guard let isbn = code.payloadStringValue else { return }
                guard !recentlyScanned.contains(isbn) else { return }

                // ROI check: bounds are in view-space points; normalize by scanner view size
                let viewSize = scanner.view.bounds.size
                guard viewSize.width > 0, viewSize.height > 0 else { break }
                let bounds = code.bounds
                let centerX = (bounds.topLeft.x + bounds.bottomRight.x) / 2 / viewSize.width
                let centerY = (bounds.topLeft.y + bounds.bottomRight.y) / 2 / viewSize.height
                guard roiRect.contains(CGPoint(x: centerX, y: centerY)) else { return }

                recentlyScanned.insert(isbn)
                HapticManager.impact(.light)
                parent.viewModel.addScannedISBN(isbn)
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .seconds(1.5))
                    self?.recentlyScanned.remove(isbn)
                }
            default:
                break
            }
        }
    }
}
