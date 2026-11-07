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
    @State private var isReordering = false
    @State private var showBookPicker = false
    @State private var searchText = ""
    @State private var selectedBook: Book? = nil
    @State private var workingBooks: [Book] = []
    @State private var draggingBook: Book? = nil
    @State private var activeDragID: UUID? = nil
    @State private var bookRowWidth: CGFloat = 0

    private var books: [Book] { list.orderedBooks }

    private var displayedBooks: [Book] {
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

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LazyVStack(spacing: 10) {
                    ForEach(displayedBooks) { book in
                        bookCardRow(book)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .animation(.snappy, value: workingBooks.map(\.id))

                Spacer(minLength: 40)
            }
            .frame(maxWidth: .infinity, minHeight: 400, alignment: .top)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if isReordering {
                withAnimation {
                    isReordering = false
                    draggingBook = nil
                    activeDragID = nil
                }
            }
        }
        .onDrop(
            of: [.text],
            delegate: ReorderDropDelegate(
                items: $workingBooks,
                draggingItem: $draggingBook,
                activeDragID: $activeDragID,
                onCommit: { updated in
                    persistBookOrder(updated)
                }
            )
        )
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
        .onDisappear {
            draggingBook = nil
            activeDragID = nil
            isReordering = false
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
                        activeDragID = nil
                    }
                }
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.primary)
            }
        } else {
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
                            withAnimation { isReordering = true }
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

    private func bookCardRow(_ book: Book) -> some View {
        HStack(spacing: AppSpacing.sm) {
            LibraryBookRow(book: book, searchText: isReordering ? "" : searchText)
            if isReordering {
                Image(systemName: "line.3.horizontal")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppColors.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            bookRowWidth = newWidth
        }
        .opacity(activeDragID == book.id ? 0 : 1.0)
        .contentShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .onTapGesture {
            if !isReordering {
                selectedBook = book
            }
        }
        .accessibilityAddTraits(.isButton)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .contextMenuIf(!isReordering) {
            bookContextMenu(for: book)
        }
        .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .onDrag {
            draggingBook = book
            let provider = NSItemProvider(object: book.id.uuidString as NSString)
            provider.attachCleanupToken {
                if draggingBook?.id == book.id { draggingBook = nil }
                if activeDragID == book.id { activeDragID = nil }
            }
            return provider
        } preview: {
            bookPreviewRow(book, width: bookRowWidth)
                .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        }
        .onDrop(
            of: [.text],
            delegate: ReorderDropDelegate(
                item: book,
                items: $workingBooks,
                draggingItem: $draggingBook,
                activeDragID: $activeDragID,
                onStart: {
                    isReordering = true
                },
                onCommit: { updated in
                    persistBookOrder(updated)
                }
            )
        )
        .accessibilityElement(children: .combine)
        .accessibilityHint(isReordering ? "Sırasını değiştirmek için basılı tutup sürükleyin" : "")
    }

    private func bookPreviewRow(_ book: Book, width: CGFloat) -> some View {
        HStack(spacing: AppSpacing.sm) {
            LibraryBookRow(book: book, searchText: "")
            Image(systemName: "line.3.horizontal")
                .font(.body.weight(.semibold))
                .foregroundStyle(AppColors.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .frame(width: width > 0 ? width : nil)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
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
            withAnimation { isReordering = true }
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
