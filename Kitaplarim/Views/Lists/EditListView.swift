//
//  EditListView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct EditListView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var list: LibraryList
    
    @State private var name: String
    @State private var symbolName: String
    @State private var showBookSelection = false
    
    let availableSymbols = [
        "list.bullet", "list.bullet.circle", "list.bullet.circle.fill",
        "bookmark", "bookmark.fill", "bookmark.circle", "bookmark.circle.fill",
        "star", "star.fill", "star.circle", "star.circle.fill",
        "heart", "heart.fill", "heart.circle", "heart.circle.fill",
        "book", "book.fill", "book.circle", "book.circle.fill",
        "person", "person.fill", "person.circle", "person.circle.fill"
    ]
    
    init(list: LibraryList) {
        self.list = list
        _name = State(initialValue: list.name)
        _symbolName = State(initialValue: list.symbolName)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("List Details") {
                    TextField("List Name", text: $name)
                    
                    Picker("Icon", selection: $symbolName) {
                        ForEach(availableSymbols, id: \.self) { symbol in
                            Label(symbol, systemImage: symbol)
                                .labelStyle(.iconOnly)
                                .tag(symbol)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
                
                Section("Books") {
                    if let books = list.books, !books.isEmpty {
                        ForEach(books) { book in
                            Text(book.title)
                        }
                        .onDelete(perform: deleteBooks)
                    } else {
                        Text("No books in this list")
                            .foregroundStyle(.secondary)
                    }
                    
                    Button("Add Books") {
                        showBookSelection = true
                    }
                }
            }
            .navigationTitle("Edit List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                        dismiss()
                    }
                    .disabled(name.isEmpty || name.count > LibraryList.maxNameLength)
                }
            }
            .sheet(isPresented: $showBookSelection) {
                BookSelectionView(list: list)
            }
        }
    }
    
    private func saveChanges() {
        list.name = name
        list.symbolName = symbolName
    }
    
    private func deleteBooks(at offsets: IndexSet) {
        // Remove from list.books
        // This requires list.books to be mutable
        if var books = list.books {
            books.remove(atOffsets: offsets)
            list.books = books
        }
    }
}
