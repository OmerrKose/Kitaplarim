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

    // Kitap çakışma uyarısı için
    @State private var showDuplicateBookAlert = false
    @State private var pendingBooks: [Book] = []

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
                    Button { showBookPicker = true } label: { Text("Kitap Ekle") }
                        .buttonStyle(.borderedProminent)
                        .tint(AppColors.accent)
                }
            } else if !searchText.isEmpty && filteredBooks.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .searchable(text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .automatic),
                    prompt: "Başlık, yazar veya yayınevi ara...")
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
        }
        .sheet(isPresented: $showBookPicker) {
            BookSelectionView(list: list, onSave: handleBookSelection)
        }
        // Çakışma uyarısı
        .alert("Kitaplar Zaten Listede", isPresented: $showDuplicateBookAlert) {
            Button("İptal", role: .cancel) { pendingBooks = [] }
            Button("Yine de Ekle") { confirmAddBooks() }
        } message: {
            let duplicateCount = pendingBooks.filter { books.contains($0) }.count
            Text("\(duplicateCount) kitap zaten bu listede mevcut. Yine de eklemek ister misiniz?")
        }
        .logViewAppearance("ListDetailView")
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var listToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            if isManaging {
                Button {
                    withAnimation { isManaging.toggle() }
                } label: {
                    Text("Bitti").fontWeight(.bold)
                }
            } else {
                Menu {
                    Button {
                        showBookPicker = true
                    } label: {
                        Label("Kitap Ekle", systemImage: "plus")
                    }

                    if !books.isEmpty {
                        Button {
                            withAnimation { isManaging.toggle() }
                        } label: {
                            Label("Listeyi Düzenle", systemImage: "list.bullet")
                        }

                        Button {
                            showEditSheet = true
                        } label: {
                            Label("Liste Ayarları", systemImage: "slider.horizontal.3")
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
            LibraryBookRow(book: book, searchText: searchText, onSelect: {
                selectedBook = book
            })
        }
    }

    // MARK: - Book Selection Handler (with duplicate check)

    private func handleBookSelection(_ selectedBooks: [Book]) {
        let duplicates = selectedBooks.filter { selected in
            books.contains(where: { $0.id == selected.id })
        }

        if duplicates.isEmpty {
            list.books = selectedBooks
            try? modelContext.save()
        } else {
            // Çakışma var — uyarı göster
            pendingBooks = selectedBooks
            showDuplicateBookAlert = true
        }
    }

    private func confirmAddBooks() {
        list.books = pendingBooks
        pendingBooks = []
        try? modelContext.save()
    }

    // MARK: - Helpers

    private func removeBook(_ book: Book) {
        withAnimation {
            list.books?.removeAll(where: { $0.id == book.id })
            book.lists?.removeAll(where: { $0.id == list.id })
            try? modelContext.save()
        }
        HapticManager.impact(.medium)
    }

    private func removeBooks(at offsets: IndexSet) {
        let toRemove = offsets.map { filteredBooks[$0] }
        withAnimation {
            for book in toRemove {
                list.books?.removeAll(where: { $0.id == book.id })
                book.lists?.removeAll(where: { $0.id == list.id })
            }
            try? modelContext.save()
        }
        HapticManager.impact(.medium)
    }

    private func moveBooks(from source: IndexSet, to destination: Int) {
        guard var arr = list.books else { return }
        arr.move(fromOffsets: source, toOffset: destination)
        list.books = arr
        try? modelContext.save()
    }
}
