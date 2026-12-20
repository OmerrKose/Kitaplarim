//
//  ScannedBooksView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import SwiftUI
import SwiftData

/// View displaying all books scanned during a batch scanning session.
/// Users can add books individually (with status selection) or add all at once.
struct ScannedBooksView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Set of item IDs detected as existing duplicates in the library
    @State private var duplicateItemIDs: Set<String> = []
    /// Items currently flashing their checkmark before row removal (prevents double-tap)
    @State private var addedItemIDs: Set<String> = []

    /// The scanner ViewModel containing the list of scanned books
    let viewModel: ScannerViewModel

    /// Duplicate check state
    @State private var pendingDuplicateItem: BookItem?
    @State private var pendingDuplicateStatus: ReadingStatus = .wantToRead
    @State private var showDuplicateAlert = false

    /// Shared tab selection for post-add-all navigation
    @AppStorage("selectedTab") private var selectedTab: AppTab = .library

    /// Callback when view is dismissed to return to scanner
    var onDismiss: (() -> Void)?

    var body: some View {
        NavigationStack {
            List {
                Group {
                if viewModel.scannedBooks.isEmpty {
                    KitaplarimEmptyStateView(
                        title: "Henüz Kitap Taranmadı",
                        systemImage: "barcode.viewfinder",
                        description: "Kitap eklemek için barkod tarayın."
                    )
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(viewModel.scannedBooks) { item in
                        HStack(spacing: 12) {
                            // Cover
                            BookCoverView(item: item, width: 44, height: 64)

                            // Info
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.headline)
                                    .lineLimit(2)
                                if !item.authors.isEmpty {
                                    Text(item.authors.joined(separator: ", "))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                // Duplicate indicator — warning pill
                                if isDuplicate(item) {
                                    HStack(spacing: 3) {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                        Text("Kitaplıkta Mevcut")
                                    }
                                    .font(.caption2.bold())
                                    .foregroundStyle(AppColors.warning)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(AppColors.warning.opacity(0.12))
                                    .clipShape(Capsule())
                                }
                            }

                            Spacer()

                            // Add / added indicator
                            let isAdded = addedItemIDs.contains(item.id)
                            Button {
                                tryAddBook(item, status: .wantToRead)
                            } label: {
                                Image(systemName: isAdded ? "checkmark.circle.fill" : (isDuplicate(item) ? "exclamationmark.circle" : "plus.circle.fill"))
                                    .font(.title2)
                                    .foregroundStyle(isAdded ? AppColors.success : (isDuplicate(item) ? AppColors.warning : AppColors.accent))
                                    .contentTransition(.symbolEffect(.replace))
                            }
                            .buttonStyle(.plain)
                            .disabled(isAdded)
                        }
                        .padding(.vertical, 4)
                        .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                    }
                    .onDelete { offsets in
                        withAnimation(AppAnimation.adaptive(AppAnimation.easeOut, reduceMotion: reduceMotion)) {
                            viewModel.removeBook(at: offsets)
                        }
                    }
                }
                }
                // Warm card rows instead of the cool system gray.
                .listRowBackground(AppColors.card)
            }
            .paperListBackground()
            .navigationTitle("Taranan Kitaplar (\(viewModel.scannedCount))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Tümünü Ekle") {
                        addAllBooks()
                    }
                    .fontWeight(.semibold)
                    .disabled(viewModel.scannedBooks.isEmpty)
                }

                ToolbarItem(placement: .bottomBar) {
                    Button {
                        dismiss()
                        onDismiss?()
                    } label: {
                        Label("Daha Fazla Tara", systemImage: "barcode.viewfinder")
                            .font(.subheadline.weight(.semibold))
                    }
                    .disabled(viewModel.isLookingUp)
                }
            }
            // Duplicate warning alert
            .alert("Zaten Kitaplıkta", isPresented: $showDuplicateAlert) {
                Button("İptal", role: .cancel) {
                    pendingDuplicateItem = nil
                }
                Button("Yine de Ekle") {
                    if let item = pendingDuplicateItem {
                        addBook(item, status: pendingDuplicateStatus)
                    }
                    pendingDuplicateItem = nil
                }
            } message: {
                if let item = pendingDuplicateItem {
                    Text("\"\(item.title)\" kütüphanenizde zaten mevcut. Tekrar eklemek istiyor musunuz?")
                }
            }
            .logViewAppearance("ScannedBooksView")
        }
        .onAppear {
            updateDuplicates()
        }
        .onChange(of: viewModel.scannedBooks.map(\.id)) { _, _ in
            updateDuplicates()
        }
    }

    // MARK: - Helpers

    /// Returns true if a book is already known to exist in the library
    private func isDuplicate(_ item: BookItem) -> Bool {
        duplicateItemIDs.contains(item.id)
    }

    /// Recomputes duplicates against one library fetch instead of fetching per scanned item.
    private func updateDuplicates() {
        guard !viewModel.scannedBooks.isEmpty else {
            duplicateItemIDs = []
            return
        }
        var descriptor = FetchDescriptor<Book>()
        descriptor.propertiesToFetch = [\.title, \.isbn]
        let index = LibraryBookIndex((try? modelContext.fetch(descriptor)) ?? [])
        duplicateItemIDs = Set(viewModel.scannedBooks.filter { index.existing(for: $0) != nil }.map(\.id))
    }

    /// Adds a book, checking for duplicates first (shows alert if found)
    private func tryAddBook(_ item: BookItem, status: ReadingStatus) {
        guard !addedItemIDs.contains(item.id) else { return }
        if isDuplicate(item) {
            pendingDuplicateItem = item
            pendingDuplicateStatus = status
            showDuplicateAlert = true
        } else {
            addBook(item, status: status)
        }
    }

    private func addBook(_ item: BookItem, status: ReadingStatus) {
        guard !addedItemIDs.contains(item.id) else { return }
        let newBook = item.toBook(status: status)
        modelContext.insert(newBook)
        HapticManager.selection()
        // Flash checkmark briefly, then remove the row once the symbol transition finishes
        withAnimation(AppAnimation.adaptive(AppAnimation.springSnappy, reduceMotion: reduceMotion), completionCriteria: .logicallyComplete) {
            _ = addedItemIDs.insert(item.id)
        } completion: {
            if let idx = viewModel.scannedBooks.firstIndex(where: { $0.id == item.id }) {
                withAnimation(AppAnimation.adaptive(AppAnimation.easeOut, reduceMotion: reduceMotion)) {
                    viewModel.removeBook(at: IndexSet([idx]))
                }
            }
            addedItemIDs.remove(item.id)
        }
    }

    /// Adds all non-duplicate books then clears the scanner list.
    private func addAllBooks() {
        let toAdd = viewModel.scannedBooks.filter { !isDuplicate($0) }
        for item in toAdd {
            let newBook = item.toBook(status: .wantToRead)
            modelContext.insert(newBook)
        }
        viewModel.reset()
        dismiss()
        selectedTab = .library
    }
}
