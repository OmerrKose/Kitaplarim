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
    @State private var viewModel = ImportExportViewModel()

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

                    Text("Goodreads kitaplarınızı içeri aktarın veya kitaplığınızı Excel ile uyumlu bir dosya olarak dışa aktarın.")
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

                    Text("Goodreads veya StoryGraph'tan indirdiğiniz dosyayı seçerek kitaplarınızı ve okuma durumlarınızı ekleyin.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        viewModel.showingFileImporter = true
                    } label: {
                        HStack {
                            if viewModel.isImporting {
                                ProgressView()
                                    .tint(.white)
                                Text("İçe aktarılıyor...")
                            } else {
                                Image(systemName: "doc.badge.plus")
                                Text("Kitaplık Dosyası Seç")
                            }
                        }
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
                    .disabled(viewModel.isImporting)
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

                    Text("Tüm kitaplığınızı (\(existingBooks.count) kitap) Excel ve Goodreads ile uyumlu bir dosya olarak dışa aktarın.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        viewModel.exportLibraryToCSV(container: modelContext.container)
                    } label: {
                        HStack {
                            if viewModel.isExporting {
                                ProgressView()
                                    .tint(.purple)
                                Text("Hazırlanıyor...")
                            } else {
                                Image(systemName: "arrow.up.doc")
                                Text("Kitaplığı CSV Olarak İndir")
                            }
                        }
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.bordered)
                    .tint(.purple)
                    .disabled(viewModel.isExporting || viewModel.isImporting)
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

                // ─── Information Note ───────────────────────────────────────
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.secondary)
                    Text("İçe aktarılan kitaplar mevcut kütüphanenizdeki kitapların üzerine yazılmaz, mükerrer kayıtlar filtrelenir.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 4)

            }
            .padding(AppSpacing.md)
        }
        .paperBackground()
        .navigationTitle("Veri Aktarımı & Yedekleme")
        .navigationBarTitleDisplayMode(.inline)
        .toast($viewModel.toastMessage)
        .fileImporter(
            isPresented: $viewModel.showingFileImporter,
            allowedContentTypes: [UTType.commaSeparatedText, UTType.plainText],
            allowsMultipleSelection: false
        ) { result in
            viewModel.handleImportResult(result, existingBooks: existingBooks)
        }
        .sheet(isPresented: $viewModel.showPreviewSheet) {
            if let pending = viewModel.pendingPreview {
                CSVImportPreviewSheet(
                    preview: pending,
                    onConfirm: {
                        viewModel.performImport(books: pending.newBooks, container: modelContext.container)
                    },
                    onCancel: {
                        viewModel.showPreviewSheet = false
                    }
                )
            }
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            if let fileURL = viewModel.exportFileURL {
                ShareActivityView(activityItems: [fileURL])
            }
        }
        .alert("Dışa Aktarma Başarısız", isPresented: $viewModel.showExportErrorAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            if let msg = viewModel.exportErrorMessage {
                Text(msg)
            }
        }
        .logViewAppearance("ImportExportView")
    }
}
