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
    
    /// The scanner ViewModel containing the list of scanned books
    let viewModel: ScannerViewModel
    
    /// Set of book IDs that have already been added to the library during this session
    @State private var addedBookIds: Set<String> = []
    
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
                            if let url = item.thumbnailURL {
                                AsyncImage(url: url) { image in
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Rectangle().foregroundStyle(.gray.opacity(0.3))
                                }
                                .frame(width: 44, height: 64)
                                .cornerRadius(6)
                                .clipped()
                            } else {
                                RoundedRectangle(cornerRadius: 6)
                                    .foregroundStyle(.gray.opacity(0.2))
                                    .frame(width: 44, height: 64)
                                    .overlay {
                                        Image(systemName: "book.closed")
                                            .foregroundStyle(.gray)
                                    }
                            }
                            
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
                            }
                            
                            Spacer()
                            
                            // Add button
                            if addedBookIds.contains(item.id) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(.green)
                                    .transition(.scale.combined(with: .opacity))
                            } else {
                                Menu {
                                    ForEach(ReadingStatus.allCases) { status in
                                        Button(status.rawValue) {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                                addBook(item, status: status)
                                            }
                                        }
                                    }
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.title2)
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                    .onDelete { offsets in
                        withAnimation {
                            viewModel.removeBook(at: offsets)
                        }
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
                        dismiss()
                        onDismiss?()
                    } label: {
                        Image(systemName: "xmark.circle")
                            .font(.title2)
                            .foregroundStyle(.gray)
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add All") {
                        addAllBooks()
                    }
                    .disabled(viewModel.scannedBooks.isEmpty || allBooksAdded)
                }
            }
        }
    }
    
    /// Returns true if all scanned books have been added to the library
    private var allBooksAdded: Bool {
        viewModel.scannedBooks.allSatisfy { addedBookIds.contains($0.id) }
    }
    
    /// Adds a single book to the library with the specified reading status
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
        addedBookIds.insert(item.id)
    }
    
    /// Adds all scanned books to the library with "Want to Read" status
    private func addAllBooks() {
        for item in viewModel.scannedBooks {
            guard !addedBookIds.contains(item.id) else { continue }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6).delay(Double(viewModel.scannedBooks.firstIndex(where: { $0.id == item.id }) ?? 0) * 0.1)) {
                addBook(item, status: .wantToRead)
            }
        }
    }
}
