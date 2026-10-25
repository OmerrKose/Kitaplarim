//
//  ImportExportView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ImportExportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var existingBooks: [Book]

    @State private var showingFileImporter = false
    @State private var isImporting = false
    @State private var toastMessage: ToastMessage? = nil

    @State private var importedCount = 0
    @State private var skippedCount = 0
    @State private var showingResultAlert = false

    @State private var exportFileURL: URL? = nil
    @State private var isExporting = false
    @State private var showShareSheet = false
    @State private var exportErrorMessage: String? = nil
    @State private var showExportErrorAlert = false

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {

                // ─── Header Banner ──────────────────────────────────────────
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.indigo.opacity(0.12))
                            .frame(width: 64, height: 64)
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(.indigo)
                    }

                    Text("Yedekleme & İçe Aktarma")
                        .font(.title2.bold())
                        .foregroundStyle(.primary)

                    Text("Goodreads ve CSV kütüphane verilerinizi tek tıkla aktarın veya tüm kütüphanenizi dışa aktarıp yedekleyin.")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }
                .padding(.top, 12)

                // ─── Import Section Card ────────────────────────────────────
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    HStack {
                        Image(systemName: "square.and.arrow.down.fill")
                            .font(.headline)
                            .foregroundStyle(.indigo)
                        Text("İçe Aktar (Goodreads & CSV)")
                            .font(.headline)
                        Spacer()
                    }

                    Text("Goodreads hesabınızdan indirdiğiniz .csv uzantılı kütüphane dosyasını seçerek tüm kitaplarınızı, puanlarınızı ve okuma durumlarınızı otomatik olarak ekleyebilirsiniz.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        showingFileImporter = true
                    } label: {
                        HStack {
                            if isImporting {
                                ProgressView()
                                    .tint(.white)
                                Text("Ayrıştırılıyor...")
                            } else {
                                Image(systemName: "doc.badge.plus")
                                Text("Goodreads CSV Dosyası Seç")
                            }
                        }
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
                    .disabled(isImporting)
                }
                .padding(AppSpacing.md)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
                )

                // ─── Export Section Card ────────────────────────────────────
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    HStack {
                        Image(systemName: "square.and.arrow.up.fill")
                            .font(.headline)
                            .foregroundStyle(.purple)
                        Text("Dışa Aktar (Yedek Al)")
                            .font(.headline)
                        Spacer()
                    }

                    Text("Kitaplarım kütüphanenizdeki tüm verileri (\(existingBooks.count) kitap) standart CSV formatında dışa aktarın ve dilediğiniz yere kaydedin.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        exportLibraryToCSV()
                    } label: {
                        HStack {
                            if isExporting {
                                ProgressView()
                                    .tint(.purple)
                                Text("Hazırlanıyor...")
                            } else {
                                Image(systemName: "arrow.up.doc")
                                Text("Kütüphaneyi CSV Olarak Paylaş / Kaydet")
                            }
                        }
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.bordered)
                    .tint(.purple)
                    .disabled(isExporting || isImporting)
                }
                .padding(AppSpacing.md)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
                )

                // ─── Info Note Card ─────────────────────────────────────────
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.indigo)
                        .font(.subheadline)
                    Text("SwiftData CloudKit senkronizasyonu etkindir. Aynı Apple ID ile giriş yapılmış tüm iOS ve macOS cihazlarınız kütüphane verilerinizi otomatik olarak eşitler.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(AppSpacing.md)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.indigo.opacity(0.06)))

            }
            .padding(AppSpacing.md)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Veri Aktarımı & Yedekleme")
        .navigationBarTitleDisplayMode(.inline)
        .toast($toastMessage)
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [.commaSeparatedText, .plainText],
            allowsMultipleSelection: false
        ) { result in
            handleImportResult(result)
        }
        .alert("İçe Aktarım Tamamlandı", isPresented: $showingResultAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text("\(importedCount) kitap kütüphanenize başarıyla eklendi.\(skippedCount > 0 ? " (\(skippedCount) zaten kütüphanede mevcut olduğu için atlandı)" : "")")
        }
        .sheet(isPresented: $showShareSheet) {
            if let fileURL = exportFileURL {
                ShareActivityView(activityItems: [fileURL])
            }
        }
        .alert("Dışa Aktarma Başarısız", isPresented: $showExportErrorAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(exportErrorMessage ?? "Bilinmeyen bir hata oluştu.")
        }
        .logViewAppearance("ImportExportView")
    }

    // MARK: - Export Logic
    private func exportLibraryToCSV() {
        guard !isExporting else { return }
        isExporting = true
        Task {
            do {
                let csvText = CSVImportExportService.exportToCSV(books: existingBooks)
                let tempDir = FileManager.default.temporaryDirectory
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy-MM-dd"
                let dateStr = formatter.string(from: Date())
                let fileURL = tempDir.appendingPathComponent("Kitaplarim_Kutuphane_\(dateStr).csv")
                try csvText.write(to: fileURL, atomically: true, encoding: .utf8)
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

    // MARK: - Import Logic
    private func handleImportResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let selectedFileURL = urls.first else { return }
            
            // Security scoped resource access
            guard selectedFileURL.startAccessingSecurityScopedResource() else {
                toastMessage = ToastMessage(message: "Dosya erişim izni alınamadı.", type: .error)
                return
            }
            defer { selectedFileURL.stopAccessingSecurityScopedResource() }

            isImporting = true
            Task {
                do {
                    let csvData = try String(contentsOf: selectedFileURL, encoding: .utf8)
                    let parsedBooks = CSVImportExportService.parseGoodreadsCSV(csvData)

                    var added = 0
                    var skipped = 0
                    
                    let existingTitles = Set(existingBooks.map { $0.title.lowercased().trimmingCharacters(in: .whitespaces) })
                    let existingISBNs = Set(existingBooks.compactMap { $0.isbn })

                    for newBook in parsedBooks {
                        let normalizedTitle = newBook.title.lowercased().trimmingCharacters(in: .whitespaces)
                        if existingTitles.contains(normalizedTitle) {
                            skipped += 1
                            continue
                        }
                        if let isbn = newBook.isbn, existingISBNs.contains(isbn) {
                            skipped += 1
                            continue
                        }

                        modelContext.insert(newBook)
                        added += 1
                    }

                    try? modelContext.save()

                    await MainActor.run {
                        importedCount = added
                        skippedCount = skipped
                        isImporting = false
                        showingResultAlert = true
                    }
                } catch {
                    await MainActor.run {
                        isImporting = false
                        toastMessage = ToastMessage(message: "CSV dosyası okunamadı: \(error.localizedDescription)", type: .error)
                    }
                }
            }

        case .failure(let error):
            toastMessage = ToastMessage(message: "Dosya seçilemedi: \(error.localizedDescription)", type: .error)
        }
    }
}
