//
//  LibraryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.addedDate, order: .reverse) private var books: [Book]
    @State private var selectedStatus: ReadingStatus?
    @State private var searchText = ""
    
    var filteredBooks: [Book] {
        books.filter { book in
            let statusMatch = selectedStatus == nil || book.status == selectedStatus
            let searchMatch = searchText.isEmpty || 
                              book.title.localizedCaseInsensitiveContains(searchText) || 
                              book.authors.contains { $0.localizedCaseInsensitiveContains(searchText) }
            return statusMatch && searchMatch
        }
    }
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredBooks) { book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        LibraryBookRow(book: book)
                    }
                }
                .onDelete(perform: deleteBooks)
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Search in library")
            .navigationTitle("My Library")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Status", selection: $selectedStatus) {
                            Text("All").tag(nil as ReadingStatus?)
                            ForEach(ReadingStatus.allCases) { status in
                                Text(status.rawValue).tag(status as ReadingStatus?)
                            }
                        }
                    } label: {
                        Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
                            .foregroundStyle(selectedStatus == nil ? AnyShapeStyle(.primary) : AnyShapeStyle(.blue))
                    }
                }
            }
            .overlay {
                if books.isEmpty {
                    ContentUnavailableView(
                        "No Books Yet",
                        systemImage: "books.vertical.fill",
                        description: Text("Search or scan to add books to your library.")
                    )
                } else if filteredBooks.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
    }
    
    private func deleteBooks(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(filteredBooks[index])
            }
        }
    }
}
