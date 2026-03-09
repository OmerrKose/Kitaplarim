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
            isHighFrameRateTrackingEnabled: false, // reduce startup cost
            isHighlightingEnabled: true
        )
        scannerViewController.delegate = context.coordinator
        return scannerViewController
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        // Defer startScanning so it doesn't block the initial layout pass
        if isScanning && !context.coordinator.isStarted {
            context.coordinator.isStarted = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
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

        init(_ parent: ScannerView) {
            self.parent = parent
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            handleItem(item)
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard let item = addedItems.first else { return }
            handleItem(item)
        }

        /// Processes a recognized barcode item and sends to ViewModel if not already scanned
        private func handleItem(_ item: RecognizedItem) {
            switch item {
            case .barcode(let code):
                guard let isbn = code.payloadStringValue else { return }
                guard !recentlyScanned.contains(isbn) else { return }
                recentlyScanned.insert(isbn)
                parent.viewModel.addScannedISBN(isbn)
                // Allow rescanning after 1.5s cooldown (ViewModel deduplicates at its level)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                    self?.recentlyScanned.remove(isbn)
                }
            default:
                break
            }
        }
    }
}
