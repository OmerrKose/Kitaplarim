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
    @State private var selectedBooks: Set<Book> = []
    
    init(list: LibraryList) {
        self.list = list
        // Initialize selectedBooks with current list.books
        _selectedBooks = State(initialValue: Set(list.books ?? []))
    }
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(books) { book in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(book.title)
                                .font(.headline)
                            Text(book.authors.joined(separator: ", "))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                        
                        if selectedBooks.contains(book) {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.blue)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        toggleSelection(for: book)
                    }
                }
            }
            .navigationTitle("Select Books")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        saveSelection()
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func toggleSelection(for book: Book) {
        if selectedBooks.contains(book) {
            selectedBooks.remove(book)
        } else {
            selectedBooks.insert(book)
        }
    }
    
    private func saveSelection() {
        // Update the list's books
        list.books = Array(selectedBooks)
    }
}
