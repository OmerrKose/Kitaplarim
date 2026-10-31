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

    /// Set of item IDs detected as existing duplicates in the library
    @State private var duplicateItemIDs: Set<String> = []

    /// The scanner ViewModel containing the list of scanned books
    let viewModel: ScannerViewModel

    /// Set of book IDs that have already been added to the library during this session
    @State private var addedBookIds: Set<String> = []

    /// Duplicate check state
    @State private var pendingDuplicateItem: BookItem?
    @State private var pendingDuplicateStatus: ReadingStatus = .wantToRead
    @State private var showDuplicateAlert = false

    /// Shared tab selection for post-add-all navigation
    @AppStorage("selectedTab") private var selectedTab: Int = 0

    /// Callback when view is dismissed to return to scanner
    var onDismiss: (() -> Void)?

    var body: some View {
        NavigationStack {
            List {
                if viewModel.scannedBooks.isEmpty {
                    ContentUnavailableView(
                        "Henüz Kitap Taranmadı",
                        systemImage: "barcode.viewfinder",
                        description: Text("Kitap eklemek için barkod tarayın.")
                    )
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(viewModel.scannedBooks) { item in
                        HStack(spacing: 12) {
                            // Cover
                            BookCoverView(item: item, width: 44, height: 64, cornerRadius: 6)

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
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                    tryAddBook(item, status: .wantToRead)
                                }
                            } label: {
                                Image(systemName: isDuplicate(item) ? "exclamationmark.circle" : "plus.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(isDuplicate(item) ? AppColors.warning : AppColors.accent)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 4)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                    .onDelete { offsets in
                        withAnimation { viewModel.removeBook(at: offsets) }
                    }
                }
            }
            .navigationTitle("Taranan Kitaplar (\(viewModel.scannedCount))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Tümünü Ekle") {
                        addAllBooks()
                    }
                    .fontWeight(.semibold)
                    .disabled(viewModel.scannedBooks.isEmpty || allBooksAdded)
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

    private var allBooksAdded: Bool {
        viewModel.scannedBooks.isEmpty
    }

    /// Returns true if a book is already known to exist in the library
    private func isDuplicate(_ item: BookItem) -> Bool {
        duplicateItemIDs.contains(item.id)
    }

    private func updateDuplicates() {
        var duplicates = Set<String>()
        for item in viewModel.scannedBooks {
            if checkIsDuplicate(item) {
                duplicates.insert(item.id)
            }
        }
        duplicateItemIDs = duplicates
    }

    private func checkIsDuplicate(_ item: BookItem) -> Bool {
        if let rawIsbn = item.isbn13?.trimmingCharacters(in: .whitespacesAndNewlines), !rawIsbn.isEmpty {
            var descriptor = FetchDescriptor<Book>(
                predicate: #Predicate<Book> { book in
                    book.isbn == rawIsbn
                }
            )
            descriptor.fetchLimit = 1
            if let matches = try? modelContext.fetch(descriptor), !matches.isEmpty {
                return true
            }
        }
        let targetTitle = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !targetTitle.isEmpty else { return false }
        var descriptor = FetchDescriptor<Book>(
            predicate: #Predicate<Book> { book in
                book.title == targetTitle
            }
        )
        descriptor.fetchLimit = 1
        if let matches = try? modelContext.fetch(descriptor), !matches.isEmpty {
            return true
        }
        return false
    }

    /// Adds a book, checking for duplicates first (shows alert if found)
    private func tryAddBook(_ item: BookItem, status: ReadingStatus) {
        if isDuplicate(item) {
            pendingDuplicateItem = item
            pendingDuplicateStatus = status
            showDuplicateAlert = true
        } else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                addBook(item, status: status)
            }
        }
    }

    private func addBook(_ item: BookItem, status: ReadingStatus) {
        let newBook = Book(
            title: item.title,
            authors: item.authors,
            isbn: item.isbn13,
            pageCount: item.pageCount,
            publisher: item.publisher,
            publishedDate: item.publishedDate,
            descriptionText: item.description,
            thumbnailURL: item.thumbnailURL,
            genre: item.genre,
            status: status
        )
        modelContext.insert(newBook)
        // Remove from scanned list after a short delay so the checkmark flashes briefly
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            if let idx = viewModel.scannedBooks.firstIndex(where: { $0.id == item.id }) {
                withAnimation { viewModel.removeBook(at: IndexSet([idx])) }
            }
        }
    }

    /// Adds all non-duplicate books then clears the scanner list.
    private func addAllBooks() {
        let toAdd = viewModel.scannedBooks.filter { !isDuplicate($0) }
        for item in toAdd {
            let newBook = Book(
                title: item.title, authors: item.authors, isbn: item.isbn13,
                pageCount: item.pageCount, publisher: item.publisher,
                publishedDate: item.publishedDate, descriptionText: item.description,
                thumbnailURL: item.thumbnailURL, genre: item.genre, status: .wantToRead
            )
            modelContext.insert(newBook)
        }
        // Clear scanner list immediately
        viewModel.reset()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            dismiss()
            selectedTab = 0
        }
    }
}
