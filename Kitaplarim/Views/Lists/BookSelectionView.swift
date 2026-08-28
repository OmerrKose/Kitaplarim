//
//  BookSelectionView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct BookSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Book.title) private var books: [Book]

    let list: LibraryList
    let onSave: (([Book]) -> Void)?

    @State private var selectedBooks: Set<Book> = []
    @State private var searchText = ""

    private var filteredBooks: [Book] {
        guard !searchText.isEmpty else { return books }
        let q = searchText.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return books.filter {
            $0.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) ||
            $0.authors.contains {
                $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
            }
        }
    }

    /// onSave callback ile çakışma yönetimi üst view'a bırakılır.
    init(list: LibraryList, onSave: (([Book]) -> Void)? = nil) {
        self.list = list
        self.onSave = onSave
        _selectedBooks = State(initialValue: Set(list.books ?? []))
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredBooks) { book in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(book.title)
                                .font(.headline)
                                .lineLimit(2)
                            if !book.authors.isEmpty {
                                Text(book.authors.joined(separator: ", "))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        if selectedBooks.contains(book) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.indigo)
                                .font(.title3)
                        } else {
                            Image(systemName: "circle")
                                .foregroundStyle(.secondary)
                                .font(.title3)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        toggleSelection(for: book)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Kitap ara...")
            .navigationTitle("Kitap Seç")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Bitti (\(selectedBooks.count))") {
                        if let onSave {
                            onSave(Array(selectedBooks))
                        } else {
                            list.books = Array(selectedBooks)
                        }
                        dismiss()
                    }
                }
            }
            .logViewAppearance("BookSelectionView")
        }
    }

    private func toggleSelection(for book: Book) {
        if selectedBooks.contains(book) {
            selectedBooks.remove(book)
        } else {
            selectedBooks.insert(book)
        }
    }
}
