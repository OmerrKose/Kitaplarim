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

    private var books: [Book] { list.orderedBooks }

    private var displayedBooks: [Book] {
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
                reorderListView
            } else {
                normalScrollView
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
            } else if !searchText.isEmpty && displayedBooks.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .searchableIf(
            !isReordering,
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
        .toolbar { listToolbar }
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
                workingBooks = books
            }
        }
        .onDisappear {
            isReordering = false
        }
    }

    // MARK: - Normal Scroll View

    private var normalScrollView: some View {
        ScrollView {
            VStack(spacing: 0) {
                LazyVStack(spacing: 10) {
                    ForEach(displayedBooks) { book in
                        bookCardRow(book, isReordering: false)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                Spacer(minLength: 40)
            }
            .frame(maxWidth: .infinity, minHeight: 400, alignment: .top)
        }
    }

    // MARK: - Reorder Mode List View

    private var reorderListView: some View {
        List {
            ForEach(workingBooks) { book in
                bookCardRow(book, isReordering: true)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                    .deleteDisabled(true)
            }
            .onMove { source, destination in
                workingBooks.move(fromOffsets: source, toOffset: destination)
                persistBookOrder(workingBooks)
            }

            Color.clear
                .frame(height: 80)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets())
                .deleteDisabled(true)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation {
                        isReordering = false
                    }
                }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, .constant(.active))
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var listToolbar: some ToolbarContent {
        if isReordering {
            ToolbarItem(placement: .topBarLeading) {
                Button("Bitti") {
                    withAnimation {
                        isReordering = false
                    }
                }
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.primary)
            }
        } else {
            if !books.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation {
                            workingBooks = books
                            isReordering = true
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                    .accessibilityLabel("Sırala")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showBookPicker = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Kitap Ekle")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if !books.isEmpty {
                        Button {
                            withAnimation {
                                workingBooks = books
                                isReordering = true
                            }
                        } label: {
                            Label("Sırala", systemImage: "arrow.up.arrow.down")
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

    // MARK: - Book Row Card

    @ViewBuilder
    private func bookCardRow(_ book: Book, isReordering: Bool) -> some View {
        let content = HStack(spacing: AppSpacing.sm) {
            LibraryBookRow(book: book, searchText: isReordering ? "" : searchText)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )

        if isReordering {
            content
                .accessibilityElement(children: .combine)
        } else {
            content
                .contentShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                .onTapGesture {
                    selectedBook = book
                }
                .accessibilityAddTraits(.isButton)
                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                .contextMenu {
                    bookContextMenu(for: book)
                }
                .accessibilityElement(children: .combine)
        }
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
            withAnimation {
                workingBooks = books
                isReordering = true
            }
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

    private func removeBook(_ book: Book) {
        withAnimation {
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
