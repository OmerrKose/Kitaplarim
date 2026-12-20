//
//  LibrarySheetRouter.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import SwiftData

enum LibrarySheet: Identifiable {
    case search
    case scanner
    case scannedList
    case manualEntry
    case customize
    case settings
    case readingSession(Book)
    case celebration(Book)
    case share(Book)

    var id: String {
        switch self {
        case .search:
            return "search"
        case .scanner:
            return "scanner"
        case .scannedList:
            return "scannedList"
        case .manualEntry:
            return "manualEntry"
        case .customize:
            return "customize"
        case .settings:
            return "settings"
        case .readingSession(let book):
            return "readingSession_\(book.id)"
        case .celebration(let book):
            return "celebration_\(book.id)"
        case .share(let book):
            return "share_\(book.id)"
        }
    }
}

struct LibrarySheetModifier: ViewModifier {
    @Binding var activeSheet: LibrarySheet?
    @State private var queuedSheet: LibrarySheet?
    var scannerVM: ScannerViewModel

    func body(content: Content) -> some View {
        content
            .sheet(item: $activeSheet, onDismiss: {
                if let next = queuedSheet {
                    queuedSheet = nil
                    activeSheet = next
                }
            }) { sheet in
                Group {
                    switch sheet {
                    case .search:
                        NavigationStack { BookSearchView(isSheet: true) }
                    case .scanner:
                        scannerSheet
                    case .scannedList:
                        ScannedBooksView(viewModel: scannerVM) {
                            queuedSheet = .scanner
                            activeSheet = nil
                        }
                    case .manualEntry:
                        BookFormView()
                    case .customize:
                        CustomizeDashboardSheetView()
                    case .settings:
                        SettingsView()
                    case .readingSession(let book):
                        ReadingSessionSheet(book: book, onComplete: {
                            queuedSheet = .celebration(book)
                            activeSheet = nil
                        })
                    case .celebration(let book):
                        BookCompletionCelebrationSheet(book: book, onShare: nil)
                    case .share(let book):
                        BookShareSheet(book: book)
                    }
                }
                .appColorScheme()
            }
    }

    @ViewBuilder
    private var scannerSheet: some View {
        BarcodeScannerSheet(
            viewModel: scannerVM,
            isScanning: Binding(
                get: {
                    if case .scanner = activeSheet { return true }
                    return false
                },
                set: { isScanning in
                    if !isScanning, case .scanner = activeSheet {
                        activeSheet = nil
                    }
                }
            ),
            onShowScannedList: {
                queuedSheet = .scannedList
                activeSheet = nil
            },
            onDismiss: { activeSheet = nil }
        )
    }
}

extension View {
    func librarySheets(activeSheet: Binding<LibrarySheet?>, scannerVM: ScannerViewModel) -> some View {
        modifier(LibrarySheetModifier(activeSheet: activeSheet, scannerVM: scannerVM))
    }
}
