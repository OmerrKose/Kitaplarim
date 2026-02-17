//
//  ListDetailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import SwiftUI

/// Detail view for a library list, showing all books in the list.
/// Provides navigation to book details and editing capabilities.
struct ListDetailView: View {
    /// The library list to display
    let list: LibraryList
    
    /// Controls the edit sheet presentation
    @State private var showEditSheet = false
    
    var body: some View {
        List {
            if let books = list.books, !books.isEmpty {
                ForEach(books) { book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        LibraryBookRow(book: book)
                    }
                }
            } else {
                Text("No books in this list")
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            print("ListDetailView opened - \(list.name)")
        }
        .navigationTitle(list.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    showEditSheet = true
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            EditListView(list: list)
        }
    }
}
