//
//  ListDetailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import SwiftUI

/// Detail view for a library list, showing all books in the list.
/// The "Düzenle" button enters book-management mode (add/remove).
struct ListDetailView: View {
    let list: LibraryList
    @State private var showEditSheet = false
    @State private var isManaging = false
    @State private var showBookPicker = false
    @State private var searchText = ""

    private var books: [Book] { list.books ?? [] }

    private var filteredBooks: [Book] {
        guard !searchText.isEmpty else { return books }
        let q = searchText.lowercased()
        return books.filter { book in
            book.title.lowercased().contains(q) ||
            book.authors.contains(where: { $0.lowercased().contains(q) })
        }
    }

    var body: some View {
        List {
            if books.isEmpty {
                Text("No books in this list yet")
                    .foregroundStyle(.secondary)
            } else if filteredBooks.isEmpty {
                Text("No matching books found")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(filteredBooks) { book in
                    bookRow(book)
                }
                .onDelete(perform: deleteHandler)
            }

            if isManaging {
                Button {
                    showBookPicker = true
                } label: {
                    Label("Add Book", systemImage: "plus.circle")
                        .foregroundStyle(.indigo)
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search in list…")
        .navigationTitle(list.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                manageButton
                if !isManaging {
                    editButton
                }
            }
        }
        .environment(\.editMode, .constant(isManaging ? EditMode.active : EditMode.inactive))
        .sheet(isPresented: $showEditSheet) {
            EditListView(list: list)
        }
        .sheet(isPresented: $showBookPicker) {
            BookSelectionView(list: list)
        }
    }

    // MARK: - Sub-views

    @ViewBuilder
    private func bookRow(_ book: Book) -> some View {
        if isManaging {
            LibraryBookRow(book: book, searchText: searchText)
        } else {
            NavigationLink(destination: BookDetailView(book: book)) {
                LibraryBookRow(book: book, searchText: searchText)
            }
        }
    }

    private var manageButton: some View {
        Button {
            withAnimation { isManaging.toggle() }
        } label: {
            Text(isManaging ? "Done" : "Edit")
                .fontWeight(isManaging ? .bold : .regular)
        }
    }

    private var editButton: some View {
        Button {
            showEditSheet = true
        } label: {
            Image(systemName: "slider.horizontal.3")
        }
        .opacity(isManaging ? 0 : 1)
        .disabled(isManaging)
    }

    // MARK: - Helpers

    private var deleteHandler: ((IndexSet) -> Void)? {
        guard isManaging else { return nil }
        return removeBooks
    }

    private func removeBooks(at offsets: IndexSet) {
        let toRemove = offsets.map { filteredBooks[$0] }
        withAnimation {
            list.books?.removeAll { book in
                toRemove.contains(where: { $0.id == book.id })
            }
        }
    }
}
