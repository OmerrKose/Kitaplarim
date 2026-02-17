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
            isHighFrameRateTrackingEnabled: true,
            isHighlightingEnabled: true
        )
        
        scannerViewController.delegate = context.coordinator
        
        return scannerViewController
    }
    
    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        if isScanning {
            try? uiViewController.startScanning()
        } else {
            uiViewController.stopScanning()
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    /// Coordinator handling DataScannerViewController delegate callbacks
    class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var parent: ScannerView
        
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
                // Prevent handling the same barcode repeatedly in one session
                guard !recentlyScanned.contains(isbn) else { return }
                recentlyScanned.insert(isbn)
                
                // Add to batch — don't close the scanner
                parent.viewModel.addScannedISBN(isbn)
            default:
                break
            }
        }
    }
}
