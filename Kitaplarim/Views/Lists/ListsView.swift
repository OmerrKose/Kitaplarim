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
                        HStack {
                            Image(systemName: list.symbolName)
                                .font(.title2)
                                .foregroundStyle(.indigo)
                            Text(list.name)
                            Spacer()
                            Text("\(list.books?.count ?? 0)")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete(perform: deleteLists)
            }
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
                .disabled(newListName.isEmpty || newListName.count > LibraryList.maxNameLength)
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
        guard !newListName.isEmpty && newListName.count <= LibraryList.maxNameLength else { return }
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
