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

    @State private var pendingAnalysis: CSVImportAnalysis? = nil
    @State private var showPreviewSheet = false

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

                    Text("Goodreads, StoryGraph ve CSV kütüphane verilerinizi tek tıkla aktarın veya tüm kütüphanenizi dışa aktarıp yedekleyin.")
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
                        Text("İçe Aktar (Goodreads & StoryGraph)")
                            .font(.headline)
                        Spacer()
                    }

                    Text("Goodreads veya StoryGraph hesabınızdan indirdiğiniz .csv uzantılı kütüphane dosyasını seçerek kitaplarınızı, puanlarınızı, okuma durumlarınızı ve notlarınızı önizleyip aktarabilirsiniz.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        showingFileImporter = true
                    } label: {
                        HStack {
                            if isImporting {
                                ProgressView()
                                    .tint(.white)
                                Text("İçe aktarılıyor...")
                            } else {
                                Image(systemName: "doc.badge.plus")
                                Text("CSV Dosyası Seç")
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

                    Text("Kitaplarım kütüphanenizdeki tüm verileri (\(existingBooks.count) kitap) standart Goodreads uyumlu CSV formatında dışa aktarın ve dilediğiniz yere kaydedin.")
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
                    Text("Dışa aktarılan CSV dosyaları Goodreads ve StoryGraph ile tam uyumludur ve Microsoft Excel'de Türkçe karakterlerin bozulmaması için UTF-8 BOM ile kaydedilir.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(AppSpacing.md)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.indigo.opacity(0.06)))

            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.groupedBackground)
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
        .sheet(isPresented: $showPreviewSheet) {
            if let analysis = pendingAnalysis {
                CSVImportPreviewSheet(
                    analysis: analysis,
                    onConfirm: {
                        performImport(records: analysis.newRecords)
                    },
                    onCancel: {
                        showPreviewSheet = false
                    }
                )
            }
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
                let fileURL = try await CSVImportExportService.exportLibraryToCSVFile(container: modelContext.container)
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

            let hasAccess = selectedFileURL.startAccessingSecurityScopedResource()
            defer {
                if hasAccess {
                    selectedFileURL.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let csvContent = try String(contentsOf: selectedFileURL, encoding: .utf8)
                let analysis = CSVImportExportService.analyzeCSVContent(csvContent, existingBooks: existingBooks)
                self.pendingAnalysis = analysis
                self.showPreviewSheet = true
            } catch {
                toastMessage = ToastMessage(message: "CSV dosyası okunamadı: \(error.localizedDescription)", type: .error)
            }

        case .failure(let error):
            toastMessage = ToastMessage(message: "Dosya seçilemedi: \(error.localizedDescription)", type: .error)
        }
    }

    private func performImport(records: [GoodreadsBookRecord]) {
        showPreviewSheet = false
        guard !records.isEmpty else { return }

        isImporting = true
        Task {
            do {
                let targetContainer = modelContext.container
                let store = LibraryBackgroundStore(modelContainer: targetContainer)
                let result = try await store.importGoodreadsRecords(records)
                await MainActor.run {
                    self.isImporting = false
                    self.toastMessage = ToastMessage(
                        message: "\(result.added) kitap kütüphanenize başarıyla eklendi.",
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

// MARK: - CSV Import Preview Sheet

struct CSVImportPreviewSheet: View {
    let analysis: CSVImportAnalysis
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Summary stat cards
                HStack(spacing: AppSpacing.sm) {
                    statCard(
                        count: analysis.newCount,
                        label: "yeni",
                        icon: "plus.circle.fill",
                        color: AppColors.statusRead
                    )
                    statCard(
                        count: analysis.existingCount,
                        label: "zaten var",
                        icon: "arrow.triangle.2.circlepath",
                        color: AppColors.statusReading
                    )
                    statCard(
                        count: analysis.invalidCount,
                        label: "hatalı satır",
                        icon: "exclamationmark.triangle.fill",
                        color: AppColors.textSecondary
                    )
                }
                .padding()

                Divider()

                if analysis.newRecords.isEmpty {
                    VStack(spacing: AppSpacing.md) {
                        Spacer()
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(AppColors.primary)
                        Text("İçe aktarılacak yeni kitap bulunamadı.")
                            .font(AppTypography.headline)
                        Text(analysis.existingCount > 0 ? "Tüm kitaplar zaten kütüphanenizde mevcut." : "Dosyada aktarılabilir kitap bulunamadı.")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Spacer()
                    }
                } else {
                    List {
                        Section("Eklenecek Kitaplar (\(analysis.newCount))") {
                            ForEach(analysis.newRecords) { record in
                                HStack(spacing: AppSpacing.sm) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(record.title)
                                            .font(AppTypography.headline)
                                            .lineLimit(2)
                                        if !record.author.isEmpty {
                                            Text(record.author)
                                                .font(AppTypography.caption)
                                                .foregroundStyle(AppColors.textSecondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    ReadingStatusBadge(status: record.status)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }

                // Action Bar
                VStack(spacing: AppSpacing.xs) {
                    Button {
                        onConfirm()
                    } label: {
                        Text(analysis.newCount > 0 ? "\(analysis.newCount) Kitabı İçe Aktar" : "Tamam")
                            .font(AppTypography.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.primary)
                    .disabled(analysis.newCount == 0)
                }
                .padding()
                .background(.ultraThinMaterial)
            }
            .navigationTitle("İçe Aktarım Önizlemesi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") {
                        onCancel()
                    }
                }
            }
        }
    }

    private func statCard(count: Int, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text("\(count)")
                .font(AppTypography.title3)
                .foregroundStyle(AppColors.textPrimary)
            Text(label)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(color.opacity(0.1))
        )
    }
}
