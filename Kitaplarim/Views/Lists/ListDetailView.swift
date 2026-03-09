//
//  ListDetailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import SwiftUI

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
        return books.filter {
            $0.title.lowercased().contains(q) ||
            $0.authors.contains(where: { $0.lowercased().contains(q) })
        }
    }

    var body: some View {
        List {
            ForEach(filteredBooks) { book in
                bookRow(book)
            }
            .onDelete { offsets in
                if isManaging { removeBooks(at: offsets) }
            }
            .onMove { from, to in
                if isManaging { moveBooks(from: from, to: to) }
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
        .overlay {
            if books.isEmpty {
                ContentUnavailableView {
                    Label("No books in this list yet", systemImage: "books.vertical")
                } description: {
                    Text("Add books to start building this list.")
                } actions: {
                    Button { showBookPicker = true } label: {
                        Text("Add Book")
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else if !searchText.isEmpty && filteredBooks.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .searchable(text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Search in list…")
        .navigationTitle(list.name)
        .navigationBarTitleDisplayMode(.large)
        .environment(\.editMode, .constant(isManaging ? .active : .inactive))
        .toolbar(content: { listToolbar })
        .sheet(isPresented: $showEditSheet) {
            EditListView(list: list)
        }
        .sheet(isPresented: $showBookPicker) {
            BookSelectionView(list: list)
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var listToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            if isManaging {
                // If actively managing, just show Done explicitly for UX
                Button {
                    withAnimation { isManaging.toggle() }
                } label: {
                    Text(LocalizedStringKey("Done")).fontWeight(.bold)
                }
            } else {
                Menu {
                    Button {
                        showBookPicker = true
                    } label: {
                        Label(LocalizedStringKey("Add Book"), systemImage: "plus")
                    }
                    
                    if !books.isEmpty {
                        Button {
                            withAnimation { isManaging.toggle() }
                        } label: {
                            Label(LocalizedStringKey("Manage List"), systemImage: "list.bullet")
                        }
                        
                        Button {
                            showEditSheet = true
                        } label: {
                            Label(LocalizedStringKey("List Settings"), systemImage: "slider.horizontal.3")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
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



    // MARK: - Helpers

    private func removeBooks(at offsets: IndexSet) {
        let toRemove = offsets.map { filteredBooks[$0] }
        withAnimation {
            list.books?.removeAll { book in
                toRemove.contains(where: { $0.id == book.id })
            }
        }
    }

    private func moveBooks(from source: IndexSet, to destination: Int) {
        guard var arr = list.books else { return }
        arr.move(fromOffsets: source, toOffset: destination)
        list.books = arr
    }
}
