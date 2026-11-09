//
//  ImportExportViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class ImportExportViewModel {
    var showingFileImporter = false
    var isImporting = false
    var toastMessage: ToastMessage? = nil

    var pendingPreview: CSVImportPreviewResponse? = nil
    var showPreviewSheet = false
    var exportFileURL: URL? = nil
    var isExporting = false
    var showShareSheet = false
    var exportErrorMessage: String? = nil
    var showExportErrorAlert = false

    func exportLibraryToCSV(container: ModelContainer) {
        guard !isExporting else { return }
        isExporting = true
        Task {
            do {
                let fileURL = try await CSVImportExportService.exportLibraryToCSVFile(container: container)
                await MainActor.run {
                    self.exportFileURL = fileURL
                    self.isExporting = false
                    self.showShareSheet = true
                }
            } catch {
                await MainActor.run {
                    self.isExporting = false
                    self.exportErrorMessage = "CSV dosyası oluşturulamadı: \(error.localizedDescription)"
                    self.showExportErrorAlert = true
                }
            }
        }
    }

    func handleImportResult(_ result: Result<[URL], Error>, existingBooks: [Book]) {
        switch result {
        case .success(let urls):
            guard let selectedFileURL = urls.first else { return }

            guard ConnectivityMonitor.shared.isOnline && ConnectivityMonitor.shared.isServerReachable else {
                toastMessage = ToastMessage(message: "İçe aktarma için sunucu bağlantısı gerekli", type: .warning)
                return
            }

            let hasAccess = selectedFileURL.startAccessingSecurityScopedResource()
            defer {
                if hasAccess {
                    selectedFileURL.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let csvContent = try String(contentsOf: selectedFileURL, encoding: .utf8)
                let compactExisting = existingBooks.map {
                    CSVImportExistingBookDto(isbn13: $0.isbn, title: $0.title, authors: $0.authors)
                }

                Task {
                    do {
                        let api = BackendBookAPI()
                        let preview = try await api.previewCSVImport(csv: csvContent, existing: compactExisting)
                        await MainActor.run {
                            self.pendingPreview = preview
                            self.showPreviewSheet = true
                        }
                    } catch {
                        await MainActor.run {
                            self.toastMessage = ToastMessage(message: "İçe aktarma için sunucu bağlantısı gerekli", type: .error)
                        }
                    }
                }
            } catch {
                toastMessage = ToastMessage(message: "CSV dosyası okunamadı: \(error.localizedDescription)", type: .error)
            }

        case .failure(let error):
            toastMessage = ToastMessage(message: "Dosya seçilemedi: \(error.localizedDescription)", type: .error)
        }
    }

    func performImport(books: [CSVImportedBookDto], container: ModelContainer) {
        showPreviewSheet = false
        guard !books.isEmpty else { return }

        isImporting = true
        Task {
            do {
                let store = LibraryBackgroundStore(modelContainer: container)
                let added = try await store.importBooks(books)
                await MainActor.run {
                    self.isImporting = false
                    self.toastMessage = ToastMessage(
                        message: "\(added) kitap kütüphanenize başarıyla eklendi.",
                        type: .success
                    )
                }
            } catch {
                await MainActor.run {
                    self.isImporting = false
                    self.toastMessage = ToastMessage(
                        message: "İçe aktarım başarısız oldu: \(error.localizedDescription)",
                        type: .error
                    )
                }
            }
        }
    }
}
