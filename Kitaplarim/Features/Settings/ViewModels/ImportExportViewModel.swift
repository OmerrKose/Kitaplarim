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

    func exportLibraryToCSV(container: ModelContainer) {
        guard !isExporting else { return }
        isExporting = true
        Task {
            do {
                let fileURL = try await CSVImportExportService.exportLibraryToCSVFile(container: container)
                exportFileURL = fileURL
                isExporting = false
                showShareSheet = true
            } catch {
                isExporting = false
                exportErrorMessage = "CSV dosyası oluşturulamadı: \(error.localizedDescription)"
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
                        pendingPreview = preview
                        showPreviewSheet = true
                    } catch let apiError as AppError {
                        switch apiError {
                        case .networkUnavailable, .timedOut, .serverUnreachable:
                            toastMessage = ToastMessage(message: "Sunucuya ulaşılamıyor. İnternet bağlantını kontrol edip tekrar dene.", type: .error)
                        case .serverError:
                            toastMessage = ToastMessage(message: "CSV dosyası sunucuda işlenemedi. Dosya biçimini kontrol edip tekrar dene.", type: .error)
                        default:
                            toastMessage = ToastMessage(message: "Dosya CSV biçiminde değil. Ayarlar > Dışa Aktar ile alınmış bir dosya seçin.", type: .error)
                        }
                    } catch {
                        toastMessage = ToastMessage(message: "CSV önizlemesi alınamadı. Dosya biçimini ve bağlantını kontrol edip tekrar dene.", type: .error)
                    }
                }
            } catch {
                toastMessage = ToastMessage(message: "CSV dosyası okunamadı. Dosyanın UTF-8 biçiminde geçerli bir CSV olduğundan emin olun.", type: .error)
            }

        case .failure:
            toastMessage = ToastMessage(message: "Dosya açılamadı. Dosyalar uygulamasından tekrar seçmeyi deneyin.", type: .error)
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
                isImporting = false
                toastMessage = ToastMessage(
                    message: "\(added) kitap kütüphanenize başarıyla eklendi.",
                    type: .success
                )
            } catch {
                isImporting = false
                toastMessage = ToastMessage(
                    message: "Kitaplar kaydedilemedi. Cihaz depolama alanını kontrol edip tekrar dene.",
                    type: .error
                )
            }
        }
    }
}
