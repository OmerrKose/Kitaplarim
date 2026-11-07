//
//  ListDetailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ListDetailView: View {
    let list: LibraryList
    @Environment(\.modelContext) private var modelContext
    @State private var showEditSheet = false
    @State private var isManaging = false
    @State private var isReordering = false
    @State private var showBookPicker = false
    @State private var searchText = ""
    @State private var selectedBook: Book? = nil
    @State private var workingBooks: [Book] = []
    @State private var draggingBook: Book? = nil

    private var books: [Book] { list.orderedBooks }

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
        Group {
            if isReordering {
                reorderScrollView
            } else {
                List {
                    ForEach(filteredBooks) { book in
                        bookRow(book)
                            .listRowBackground(AppColors.card)
                            .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            .contextMenu {
                                Button {
                                    withAnimation { isReordering = true }
                                } label: {
                                    Label("Sırala", systemImage: "arrow.up.arrow.down")
                                }
                                Button(role: .destructive) {
                                    removeBook(book)
                                } label: {
                                    Label("Listeden Çıkar", systemImage: "trash")
                                }
                            }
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
                                .foregroundStyle(AppColors.primary)
                        }
                        .accessibilityLabel("Kitap Ekle")
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .paperBackground()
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
                    .tint(AppColors.primaryFill)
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
        .onChange(of: books, initial: true) { _, newBooks in
            if draggingBook == nil {
                workingBooks = newBooks
            }
        }
        .onChange(of: isReordering) { _, reordering in
            if reordering {
                workingBooks = books
            } else {
                draggingBook = nil
            }
        }
    }

    private var displayedWorkingBooks: [Book] {
        guard !searchText.isEmpty else { return workingBooks }
        let q = searchText.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return workingBooks.filter {
            $0.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) ||
            $0.authors.contains(where: {
                $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
            }) ||
            ($0.publisher ?? "").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var listToolbar: some ToolbarContent {
        if isReordering {
            ToolbarItem(placement: .topBarLeading) {
                Button("Bitti") {
                    withAnimation {
                        isReordering = false
                        draggingBook = nil
                    }
                }
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.primary)
                .accessibilityLabel("Sıralamayı Bitir")
            }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            if isManaging {
                Button {
                    withAnimation { isManaging.toggle() }
                } label: {
                    Text("Bitti").fontWeight(.bold)
                }
                .accessibilityLabel("Düzenlemeyi Bitir")
            } else if !isReordering {
                Button {
                    showBookPicker = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Kitap Ekle")

                Menu {
                    if !books.isEmpty {
                        Button {
                            withAnimation { isReordering = true }
                        } label: {
                            Label("Sırala", systemImage: "arrow.up.arrow.down")
                        }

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

    // MARK: - Reorder Mode

    private var reorderScrollView: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(displayedWorkingBooks) { book in
                    reorderBookRow(book)
                        .opacity(draggingBook?.id == book.id ? 0.35 : 1.0)
                        .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                        .onDrag {
                            draggingBook = book
                            return NSItemProvider(object: book.id.uuidString as NSString)
                        } preview: {
                            reorderBookRow(book)
                                .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                        }
                        .onDrop(
                            of: [.text],
                            delegate: ReorderDropDelegate(
                                item: book,
                                items: $workingBooks,
                                draggingItem: $draggingBook,
                                onCommit: { updated in
                                    persistBookOrder(updated)
                                }
                            )
                        )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .animation(.snappy, value: workingBooks.map(\.id))
        }
        .onDrop(
            of: [.text],
            delegate: ReorderDropDelegate(
                items: $workingBooks,
                draggingItem: $draggingBook,
                onCommit: { updated in
                    persistBookOrder(updated)
                }
            )
        )
        .transparentNavigationBar()
    }

    private func reorderBookRow(_ book: Book) -> some View {
        HStack(spacing: AppSpacing.sm) {
            LibraryBookRow(book: book, searchText: "")
            Image(systemName: "line.3.horizontal")
                .font(.body.weight(.semibold))
                .foregroundStyle(AppColors.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
        .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Sırasını değiştirmek için basılı tutup sürükleyin")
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

    private func persistBookOrder(_ updated: [Book]) {
        list.bookOrder = updated.map(\.id)
        do {
            try modelContext.save()
        } catch {
            AppLog.persistence.error("Failed to save reordered list books: \(error.localizedDescription)")
        }
    }

    private func moveBooks(from source: IndexSet, to destination: Int) {
        var arr = list.orderedBooks
        arr.move(fromOffsets: source, toOffset: destination)
        persistBookOrder(arr)
    }
}
