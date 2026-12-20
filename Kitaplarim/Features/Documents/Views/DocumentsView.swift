//
//  DocumentsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct DocumentsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Bindable var router: DocumentsRouter

    @Query private var documents: [ReaderDocument]
    @State private var filter: DocumentsFilter = .all
    @AppStorage("documentsSort") private var sort: DocumentsSort = .lastOpened
    @State private var searchText = ""
    @State private var showImporter = false
    @State private var alertMessage: String?
    @State private var documentToRename: ReaderDocument?
    @State private var showRename = false
    @State private var renameText = ""
    @State private var documentToDelete: ReaderDocument?

    private let store = ReaderDocumentStore()

    var body: some View {
        NavigationStack(path: $router.path) {
            content
                .paperBackground()
                .navigationTitle("Dosyalarım")
                .navigationBarTitleDisplayMode(.inline)
                .transparentNavigationBar()
                .searchableIf(!documents.isEmpty, text: $searchText, prompt: "Dosya ara...")
                .toolbar { toolbarContent }
                .navigationDestination(for: ReaderDocument.self) { document in
                    DocumentReaderView(document: document)
                }
                .fileImporter(
                    isPresented: $showImporter,
                    allowedContentTypes: [.pdf, .plainText],
                    allowsMultipleSelection: true,
                    onCompletion: importFiles
                )
                .task { await store.reconcile(context: modelContext) }
                .onChange(of: scenePhase) { _, phase in
                    // Not while a document is open: a file deleted in the Files app meanwhile would
                    // delete the model under the reader. The next return to the list catches it.
                    if phase == .active, router.path.isEmpty {
                        Task { await store.reconcile(context: modelContext) }
                    }
                }
                .messageAlert("Dosyalar", message: $alertMessage)
                .alert("Yeniden Adlandır", isPresented: $showRename, presenting: documentToRename) { document in
                    TextField("Dosya adı", text: $renameText)
                    Button("İptal", role: .cancel) {}
                    Button("Kaydet") {
                        store.rename(document, to: renameText)
                    }
                    .disabled(renameText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .destructiveConfirmation(
                    item: $documentToDelete,
                    title: { "\"\($0.title)\" silinsin mi?" },
                    message: { _ in "Dosya bu cihazdan kalıcı olarak silinir ve okuma ilerlemesi kaybolur." }
                ) { document in
                    DocumentThumbnailProvider.shared.removeThumbnail(for: document.id)
                    store.delete(document, context: modelContext)
                }
        }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        if documents.isEmpty {
            KitaplarimEmptyStateView(
                title: "Henüz dosya yok",
                systemImage: "doc.text",
                description: "PDF ve TXT dosyalarını ekle; kaldığın yer kaydedilir, dosyalar yalnızca bu cihazda kalır. Paylaş menüsünden \"Kitaplarım\"a da gönderebilirsin."
            ) {
                EmptyStateActionButton(title: "Dosya Ekle", systemImage: "plus") {
                    showImporter = true
                }
            }
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    if filter == .all, searchText.isEmpty,
                       let candidate = DocumentsListQuery.continueCandidate(in: documents) {
                        ContinueReadingDocumentCard(document: candidate) {
                            router.open(candidate)
                        }
                        .padding(.bottom, AppSpacing.sm)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(DocumentsFilter.allCases) { item in
                                let count = DocumentsListQuery.apply(to: documents, filter: item, sort: sort, searchText: "").count
                                let label = count > 0 ? "\(item.title) \(count)" : item.title
                                FilterChip(
                                    title: label,
                                    isSelected: filter == item
                                ) {
                                    guard filter != item else { return }
                                    filter = item
                                    HapticManager.selection()
                                }
                                .opacity(count == 0 && filter != item ? 0.55 : 1)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .padding(.bottom, AppSpacing.xs)

                    if visibleDocuments.isEmpty {
                        Text(searchText.isEmpty ? "Bu filtrede dosya yok." : "Aramayla eşleşen dosya yok.")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(.top, AppSpacing.xl)
                    }

                    ForEach(visibleDocuments) { document in
                        NavigationLink(value: document) {
                            DocumentRowView(document: document)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .listCardRowStyle()
                                .contentShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                        .contextMenu {
                            DocumentContextMenu(
                                document: document,
                                onRename: {
                                    renameText = document.title
                                    documentToRename = document
                                    showRename = true
                                },
                                onDelete: { documentToDelete = document }
                            )
                        }
                    }

                    Text("\(documents.count) dosya · \(DocumentFormatting.size(ReaderDocumentStore.totalStorageBytes(documents))) bu cihazda")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textTertiary)
                        .padding(.top, AppSpacing.md)
                }
                .padding(.horizontal, AppSpacing.screenHorizontal)
                .padding(.vertical, 12)
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if !documents.isEmpty {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sıralama", selection: $sort) {
                        ForEach(DocumentsSort.allCases) { Text($0.title).tag($0) }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 17))
                        .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel("Sırala")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                showImporter = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 17))
                    .foregroundStyle(AppColors.primary)
            }
            .accessibilityLabel("Dosya ekle")
        }
    }

    private var visibleDocuments: [ReaderDocument] {
        DocumentsListQuery.apply(to: documents, filter: filter, sort: sort, searchText: searchText)
    }

    // MARK: - Import

    /// Imports picked files, opens a single pick in the reader and reports errors and duplicates.
    private func importFiles(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, !urls.isEmpty else {
            if case .failure = result {
                alertMessage = "Dosya açılamadı. Dosyalar uygulamasından PDF veya TXT seçerek tekrar dene."
            }
            return
        }
        Task {
            BlockingLoadingCenter.shared.begin()
            var errors: [String] = []
            var results: [ReaderDocumentImportResult] = []
            for url in urls {
                do {
                    results.append(try await store.importFile(from: url, context: modelContext))
                } catch {
                    errors.append("\"\(url.lastPathComponent)\" eklenemedi. Dosyanın bozuk olmayan bir PDF veya TXT olduğundan emin ol.")
                }
            }
            BlockingLoadingCenter.shared.end()

            let duplicates = results.filter(\.wasAlreadyImported).count
            if urls.count == 1, let only = results.first {
                // A single file goes straight to the reader, even if it was already added before.
                router.open(only.document)
            } else if duplicates > 0 {
                errors.append(duplicates == 1 ? "1 dosya zaten ekliydi." : "\(duplicates) dosya zaten ekliydi.")
            }
            if !errors.isEmpty {
                alertMessage = errors.joined(separator: "\n\n")
            }
        }
    }
}
