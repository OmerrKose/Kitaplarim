//
//  SeriesBooksView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import SwiftUI
import SwiftData

struct SeriesBooksView: View {
    let seriesName: String
    @Environment(\.modelContext) private var modelContext
    @Query private var allBooks: [Book]

    @State private var selectedBookForDetail: Book? = nil
    @State private var selectedBookForEdit: Book? = nil

    private var seriesBooks: [Book] {
        let trimmed = seriesName.trimmingCharacters(in: .whitespacesAndNewlines)
        return allBooks
            .filter {
                ($0.series?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
                    .localizedCaseInsensitiveCompare(trimmed) == .orderedSame
            }
            .sorted { SeriesOrder.areBooksOrderedBefore($0, $1) }
    }

    var body: some View {
        AllBooksLibraryView(
            books: seriesBooks,
            customTitle: seriesName,
            onSelect: { selectedBookForDetail = $0 },
            onEdit: { selectedBookForEdit = $0 },
            onDelete: { book in
                LibrarySyncService.shared.recordDeletion(bookId: book.id)
                modelContext.delete(book)
            },
            onStartSession: { book in
                selectedBookForDetail = book
            },
            onIncrementProgress: { book, delta in
                withAnimation {
                    WidgetDataSyncService.shared.clearPendingPage(for: book.id)
                    book.incrementProgress(by: delta)
                    try? modelContext.save()
                }
            }
        )
        .navigationDestination(item: $selectedBookForDetail) { book in
            BookDetailView(book: book)
        }
        .navigationDestination(item: $selectedBookForEdit) { book in
            BookFormView(book: book)
        }
    }
}
