//
//  ListsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct ListsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \LibraryList.name) private var lists: [LibraryList]
    @State private var showCreateAlert = false
    @State private var newListName = ""
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(lists) { list in
                    NavigationLink(destination: ListDetailView(list: list)) {
                        HStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(.indigo.opacity(0.1))
                                    .frame(width: 40, height: 40)
                                Image(systemName: list.symbolName)
                                    .font(.headline)
                                    .foregroundStyle(.indigo)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(list.name)
                                    .font(.headline)
                                Text("\(list.books?.count ?? 0) books")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onDelete(perform: deleteLists)
            }
            .listStyle(.insetGrouped)
            .navigationTitle("My Lists")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCreateAlert = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .alert("New List", isPresented: $showCreateAlert) {
                TextField("List Name", text: $newListName)
                Button("Cancel", role: .cancel) { newListName = "" }
                Button("Create") {
                    createList()
                }
            }
            .overlay {
                if lists.isEmpty {
                    ContentUnavailableView(
                        "No Lists",
                        systemImage: "list.bullet.rectangle.portrait",
                        description: Text("Create lists to organize your library.")
                    )
                }
            }
        }
    }
    
    private func createList() {
        guard !newListName.isEmpty else { return }
        let list = LibraryList(name: newListName)
        modelContext.insert(list)
        newListName = ""
    }
    
    private func deleteLists(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(lists[index])
            }
        }
    }
}

struct ListDetailView: View {
    let list: LibraryList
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
