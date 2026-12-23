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
    @State private var isReordering = false
    @State private var showBookPicker = false
    @State private var searchText = ""
    @State private var selectedBook: Book? = nil
    @State private var workingBooks: [Book] = []

    var body: some View {
        // `orderedBooks` sorts on every access, so read it once per render.
        let books = list.orderedBooks
        let displayedBooks = BookSearchQuery(searchText).map { query in books.filter { query.matches($0) } } ?? books
        Group {
            if isReordering {
                ReorderableCardList(
                    items: $workingBooks,
                    onReorder: { persistBookOrder($0) },
                    onDismiss: {
                        withAnimation(AppAnimation.easeOut) {
                            isReordering = false
                        }
                    }
                ) { book in
                    LibraryBookRow(book: book, searchText: "")
                }
            } else {
                normalScrollView(displayedBooks)
            }
        }
        .paperBackground()
        .overlay {
            if books.isEmpty {
                KitaplarimEmptyStateView(
                    title: "Bu listede henüz kitap yok",
                    systemImage: "books.vertical",
                    description: "Başlamak için kitap ekle.",
                    actionTitle: "Kitap Ekle",
                    actionSystemImage: "plus"
                ) {
                    showBookPicker = true
                }
            } else if !searchText.isEmpty && displayedBooks.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .searchableIf(
            !isReordering && !books.isEmpty,
            text: $searchText,
            placement: .navigationBarDrawer(displayMode: .automatic),
            prompt: "Başlık, yazar veya yayınevi ara..."
        )
        .toolbar(isReordering ? .hidden : .automatic, for: .tabBar)
        .navigationBarBackButtonHidden(isReordering)
        .navigationTitle(list.name)
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
        .navigationDestination(item: $selectedBook) { book in
            BookDetailView(book: book)
        }
        .toolbar { listToolbar(hasBooks: !books.isEmpty) }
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
            if !isReordering {
                workingBooks = newBooks
            }
        }
        .onChange(of: isReordering) { _, reordering in
            if reordering {
                workingBooks = list.orderedBooks
            }
        }
        .onDisappear {
            isReordering = false
        }
    }

    // MARK: - Normal Scroll View

    private func normalScrollView(_ displayedBooks: [Book]) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                if !displayedBooks.isEmpty {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(displayedBooks.enumerated()), id: \.element.id) { index, book in
                            LibraryBookRow(book: book, searchText: searchText, onSelect: { selectedBook = book })
                                .padding(.horizontal, AppSpacing.md)
                                .padding(.vertical, 12)
                                .contextMenu {
                                    bookContextMenu(for: book)
                                }

                            if index < displayedBooks.count - 1 {
                                Divider()
                                    .padding(.leading, 82)
                                    .padding(.trailing, AppSpacing.md)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                    .appCardSurface()
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.vertical, 12)
                }

                Spacer(minLength: 40)
            }
            .frame(maxWidth: .infinity, minHeight: 400, alignment: .top)
        }
    }


    // MARK: - Toolbar

    @ToolbarContentBuilder
    private func listToolbar(hasBooks: Bool) -> some ToolbarContent {
        if isReordering {
            ToolbarItem(placement: .topBarLeading) {
                Button("Bitti") {
                    withAnimation(AppAnimation.easeOut) {
                        isReordering = false
                    }
                }
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.primary)
            }
        } else {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showBookPicker = true
                    } label: {
                        Label("Kitap Ekle", systemImage: "plus")
                    }

                    if hasBooks {
                        Button {
                            startReordering()
                        } label: {
                            Label("Sırala", systemImage: "arrow.up.arrow.down")
                        }
                    }

                    Divider()

                    Button {
                        showEditSheet = true
                    } label: {
                        Label("Liste Ayarları", systemImage: "slider.horizontal.3")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel("Seçenekler")
            }
        }
    }

    // MARK: - Book Row Card

    private func bookCardRow(_ book: Book) -> some View {
        HStack(spacing: AppSpacing.sm) {
            LibraryBookRow(book: book, searchText: searchText)
        }
        .listCardRowStyle()
        .tappableCard(action: { selectedBook = book }) {
            bookContextMenu(for: book)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Context Menu

    @ViewBuilder
    private func bookContextMenu(for book: Book) -> some View {
        Button {
            selectedBook = book
        } label: {
            Label("Detayı Aç", systemImage: "book")
        }
        Button {
            startReordering()
        } label: {
            Label("Sırala", systemImage: "arrow.up.arrow.down")
        }
        Divider()
        Button(role: .destructive) {
            removeBook(book)
        } label: {
            Label("Listeden Çıkar", systemImage: "trash")
        }
    }

    // MARK: - Helpers

    private func startReordering() {
        withAnimation(AppAnimation.easeOut) {
            workingBooks = list.orderedBooks
            isReordering = true
        }
    }

    private func removeBook(_ book: Book) {
        withAnimation(AppAnimation.easeOut) {
            ListMembership.remove(book: book, from: list, in: modelContext)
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
}
