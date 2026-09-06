//
//  StatDetailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.02.2026.
//

import SwiftUI
import SwiftData

struct StatDetailView: View {
    let status: ReadingStatus?

    @Query private var allBooks: [Book]

    private var books: [Book] {
        if let status {
            return allBooks.filter { $0.status == status }
        }
        return allBooks
    }

    private var title: LocalizedStringKey {
        switch status {
        case .read:         return "Read"
        case .reading:      return "Reading"
        case .wantToRead:   return "Want to Read"
        case .didNotFinish: return "Did Not Finish"
        case nil:           return "Total Books"
        }
    }

    private var icon: String {
        switch status {
        case .read:         return "checkmark.circle.fill"
        case .reading:      return "book.fill"
        case .wantToRead:   return "bookmark.fill"
        case .didNotFinish: return "bookmark.slash.fill"
        case nil:           return "books.vertical.fill"
        }
    }

    private var color: Color {
        switch status {
        case .read:         return .green
        case .reading:      return .blue
        case .wantToRead:   return .orange
        case .didNotFinish: return .purple
        case nil:           return .indigo
        }
    }

    var body: some View {
        Group {
            if books.isEmpty {
                ContentUnavailableView {
                    Label(title, systemImage: icon)
                } description: {
                    Text("No books here yet.")
                }
            } else {
                List(books) { book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        LibraryBookRow(book: book, searchText: "")
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Label("\(books.count)", systemImage: icon)
                    .font(.subheadline.bold())
                    .foregroundStyle(color)
            }
        }
        .logViewAppearance("StatDetailView")
    }
}
