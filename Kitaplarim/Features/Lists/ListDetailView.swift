//
//  ListDetailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import SwiftUI
import SwiftData

struct ListDetailView: View {
    let list: LibraryList
    @Environment(\.modelContext) private var modelContext
    @State private var showEditSheet = false
    @State private var isManaging = false
    @State private var showBookPicker = false
    @State private var searchText = ""
    @State private var selectedBook: Book? = nil

    private var books: [Book] { list.books ?? [] }

    private var filteredBooks: [Book] {
        guard !searchText.isEmpty else { return books }
        let q = searchText.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return books.filter {
            $0.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) ||
            $0.authors.contains(where: {
                $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
            }) ||
            ($0.publisher ?? "").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
        }
    }

    var body: some View {
        List {
            ForEach(filteredBooks) { book in
                bookRow(book)
                    .listRowBackground(AppColors.card)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            removeBook(book)
                        } label: {
                            Label("Listeden Çıkar", systemImage: "trash")
                        }
                    }
            }
            .onDelete { offsets in
                removeBooks(at: offsets)
            }
            .onMove { from, to in
                if isManaging { moveBooks(from: from, to: to) }
            }

            if isManaging {
                Button {
                    showBookPicker = true
                } label: {
                    Label("Kitap Ekle", systemImage: "plus.circle")
                        .foregroundStyle(AppColors.accent)
                }
                .accessibilityLabel("Kitap Ekle")
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppColors.background.ignoresSafeArea())
        .overlay {
            if books.isEmpty {
                ContentUnavailableView {
                    Label("Bu listede henüz kitap yok", systemImage: "books.vertical")
                } description: {
                    Text("Başlamak için kitap ekle.")
                } actions: {
                    Button {
                        showBookPicker = true
                    } label: {
                        Text("Kitap Ekle")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.accent)
                    .accessibilityLabel("Kitap Ekle")
                }
            } else if !searchText.isEmpty && filteredBooks.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .searchable(
            text: $searchText,
            placement: .navigationBarDrawer(displayMode: .automatic),
            prompt: "Başlık, yazar veya yayınevi ara..."
        )
        .navigationTitle(list.name)
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
        .navigationDestination(item: $selectedBook) { book in
            BookDetailView(book: book)
        }
        .environment(\.editMode, .constant(isManaging ? .active : .inactive))
        .toolbar(content: { listToolbar })
        .sheet(isPresented: $showEditSheet) {
            EditListView(list: list)
                .appColorScheme()
        }
        .sheet(isPresented: $showBookPicker) {
            BookSelectionView(list: list)
                .appColorScheme()
        }
        .logViewAppearance("ListDetailView")
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var listToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            if isManaging {
                Button {
                    withAnimation { isManaging.toggle() }
                } label: {
                    Text("Bitti").fontWeight(.bold)
                }
                .accessibilityLabel("Düzenlemeyi Bitir")
            } else {
                Button {
                    showBookPicker = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Kitap Ekle")

                Menu {
                    if !books.isEmpty {
                        Button {
                            withAnimation { isManaging.toggle() }
                        } label: {
                            Label("Listeyi Düzenle", systemImage: "list.bullet")
                        }
                    }

                    Button {
                        showEditSheet = true
                    } label: {
                        Label("Liste Ayarları", systemImage: "slider.horizontal.3")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Daha Fazla Seçenek")
            }
        }
    }

    // MARK: - Sub-views

    @ViewBuilder
    private func bookRow(_ book: Book) -> some View {
        if isManaging {
            LibraryBookRow(book: book, searchText: searchText)
        } else {
            LibraryBookRow(book: book, searchText: searchText, onSelect: {
                selectedBook = book
            })
        }
    }

    // MARK: - Helpers

    private func removeBook(_ book: Book) {
        withAnimation {
            ListMembership.remove(book: book, from: list, in: modelContext)
        }
    }

    private func removeBooks(at offsets: IndexSet) {
        let toRemove = offsets.map { filteredBooks[$0] }
        withAnimation {
            ListMembership.remove(books: toRemove, from: list, in: modelContext)
        }
    }

    private func moveBooks(from source: IndexSet, to destination: Int) {
        guard var arr = list.books else { return }
        arr.move(fromOffsets: source, toOffset: destination)
        list.books = arr
        do {
            try modelContext.save()
        } catch {
            AppLog.persistence.error("Failed to save reordered list books: \(error.localizedDescription)")
        }
    }
}
