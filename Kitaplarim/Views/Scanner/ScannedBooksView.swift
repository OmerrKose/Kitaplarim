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

    /// Query existing books for duplicate detection
    @Query private var existingBooks: [Book]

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
                        "No Books Scanned",
                        systemImage: "barcode.viewfinder",
                        description: Text("Scan barcodes to add books here.")
                    )
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(viewModel.scannedBooks) { item in
                        HStack(spacing: 12) {
                            // Cover
                            Group {
                                if let url = item.thumbnailURL {
                                    AsyncImage(url: url) { image in
                                        image.resizable().aspectRatio(contentMode: .fill)
                                    } placeholder: {
                                        Rectangle().foregroundStyle(.gray.opacity(0.3))
                                    }
                                } else {
                                    RoundedRectangle(cornerRadius: 6)
                                        .foregroundStyle(.gray.opacity(0.2))
                                        .overlay {
                                            Image(systemName: "book.closed").foregroundStyle(.gray)
                                        }
                                }
                            }
                            .frame(width: 44, height: 64)
                            .cornerRadius(6)
                            .clipped()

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
                                // Duplicate indicator — bold orange pill
                                if isDuplicate(item) {
                                    HStack(spacing: 3) {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                        Text("Already in library")
                                    }
                                    .font(.caption2.bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Color.orange)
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
                                    .foregroundStyle(isDuplicate(item) ? .orange : .blue)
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
            .navigationTitle("Scanned Books (\(viewModel.scannedCount))")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                print("ScannedBooksView opened")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()          // X: close only, do NOT reopen scanner
                    } label: {
                        Image(systemName: "xmark.circle")
                            .font(.title2)
                            .foregroundStyle(.gray)
                    }
                }

                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                        onDismiss?()       // Scan More: dismiss then reopen scanner
                    } label: {
                        Label("Scan More", systemImage: "barcode.viewfinder")
                            .font(.subheadline)
                    }
                    .disabled(viewModel.isLookingUp)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Add All") {
                        addAllBooks()
                    }
                    .disabled(viewModel.scannedBooks.isEmpty || allBooksAdded)
                }
            }
            // Duplicate warning alert
            .alert("Already in Library", isPresented: $showDuplicateAlert) {
                Button("Cancel", role: .cancel) {
                    pendingDuplicateItem = nil
                }
                Button("Add Anyway") {
                    if let item = pendingDuplicateItem {
                        addBook(item, status: pendingDuplicateStatus)
                    }
                    pendingDuplicateItem = nil
                }
            } message: {
                if let item = pendingDuplicateItem {
                    Text("\"\(item.title)\" is already in your library. Add it again?")
                }
            }
        }
    }

    // MARK: - Helpers

    private var allBooksAdded: Bool {
        viewModel.scannedBooks.isEmpty
    }

    /// Returns true if a book with the same ISBN already exists in the library
    private func isDuplicate(_ item: BookItem) -> Bool {
        guard let isbn = item.isbn13 else { return false }
        return existingBooks.contains { $0.isbn == isbn }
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            dismiss()
            selectedTab = 0
        }
    }
}
