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
    @Query(sort: \LibraryList.sortOrder) private var lists: [LibraryList]
    @State private var showCreateAlert = false
    @State private var newListName = ""
    @State private var searchText = ""
    @AppStorage("listsViewIsGrid") private var isGridMode: Bool = true

    var filteredLists: [LibraryList] {
        guard !searchText.isEmpty else { return lists }
        let query = searchText.lowercased()
        return lists.filter { list in
            if list.name.lowercased().contains(query) { return true }
            if let books = list.books {
                return books.contains { book in
                    book.title.lowercased().contains(query) ||
                    book.authors.contains { $0.lowercased().contains(query) }
                }
            }
            return false
        }
    }

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            Group {
                if isGridMode {
                    gridScrollView
                } else {
                    List {
                        ForEach(filteredLists) { list in
                            NavigationLink(destination: ListDetailView(list: list)) {
                                ListRow(list: list, highlightText: searchText)
                            }
                        }
                        .onDelete(perform: deleteLists)
                        .onMove(perform: moveLists)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search lists or books...")
            .navigationTitle("My Lists")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) { isGridMode.toggle() }
                    } label: {
                        Image(systemName: isGridMode ? "list.bullet" : "square.grid.3x3")
                    }
                }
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
                Button("Create") { createList() }
                    .disabled(newListName.isEmpty || newListName.count > LibraryList.maxNameLength)
            }
            .overlay {
                if lists.isEmpty {
                    ContentUnavailableView(
                        "No Lists",
                        systemImage: "list.bullet.rectangle.portrait",
                        description: Text("Create lists to organize your library.")
                    )
                } else if filteredLists.isEmpty && !searchText.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
    }

    private var gridScrollView: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 12) {
                ForEach(filteredLists) { list in
                    NavigationLink(destination: ListDetailView(list: list)) {
                        ListGridCard(list: list)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private func createList() {
        guard !newListName.isEmpty && newListName.count <= LibraryList.maxNameLength else { return }
        let list = LibraryList(name: newListName)
        modelContext.insert(list)
        newListName = ""
    }

    private func moveLists(from source: IndexSet, to destination: Int) {
        var reordered = lists
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, list) in reordered.enumerated() {
            list.sortOrder = index
        }
    }

    private func deleteLists(offsets: IndexSet) {
        withAnimation {
            let listsToDelete = offsets.map { filteredLists[$0] }
            for list in listsToDelete {
                modelContext.delete(list)
            }
        }
    }
}
