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

    // Drag-and-drop state (grid only) — artık sadece drop hedefi vurgulanıyor
    @State private var targetedListID: UUID? = nil

    // Düzenleme için
    @State private var listToEdit: LibraryList? = nil
    @State private var listToDelete: LibraryList? = nil
    @State private var showDeleteConfirm = false

    // İsim çakışması uyarısı
    @State private var showDuplicateNameAlert = false

    var filteredLists: [LibraryList] {
        guard !searchText.isEmpty else { return lists }
        let query = searchText.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        
        return lists.filter { list in
            if list.name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(query) { return true }
            if let books = list.books {
                return books.contains { $0.matches(query: searchText) }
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
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    listToDelete = list
                                    showDeleteConfirm = true
                                } label: {
                                    Label("Sil", systemImage: "trash")
                                }
                                Button {
                                    listToEdit = list
                                } label: {
                                    Label("Düzenle", systemImage: "pencil")
                                }
                                .tint(.indigo)
                            }
                        }
                        .onMove(perform: moveLists)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Liste veya kitap ara...")
            .navigationTitle("Listelerim")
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
            // Yeni liste oluşturma alert
            .alert("Yeni Liste", isPresented: $showCreateAlert) {
                TextField("Liste Adı", text: $newListName)
                Button("İptal", role: .cancel) { newListName = "" }
                Button("Oluştur") { tryCreateList() }
                    .disabled(newListName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            // Aynı isimde liste çakışma uyarısı
            .alert("Liste Zaten Var", isPresented: $showDuplicateNameAlert) {
                Button("İptal", role: .cancel) { newListName = "" }
                Button("Yine de Oluştur") { createList() }
            } message: {
                Text("\"\(newListName)\" adında bir liste zaten mevcut. Yine de oluşturmak ister misiniz?")
            }
            // Silme onayı
            .alert("Listeyi Sil", isPresented: $showDeleteConfirm) {
                Button("İptal", role: .cancel) { listToDelete = nil }
                Button("Sil", role: .destructive) {
                    if let list = listToDelete { deleteList(list) }
                    listToDelete = nil
                }
            } message: {
                Text("\"\(listToDelete?.name ?? "")\" listesi kalıcı olarak silinecek.")
            }
            .sheet(item: $listToEdit) { list in
                EditListView(list: list)
            }
            .overlay {
                if lists.isEmpty {
                    ContentUnavailableView(
                        "Liste Yok",
                        systemImage: "list.bullet.rectangle.portrait",
                        description: Text("Kütüphaneni düzenlemek için liste oluştur.")
                    )
                } else if filteredLists.isEmpty && !searchText.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
    }

    // MARK: - Grid

    private var gridScrollView: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 12) {
                ForEach(filteredLists) { list in
                    NavigationLink(destination: ListDetailView(list: list)) {
                        ListGridCard(list: list)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            // Sadece drop hedefi büyüyor — kaynak gri kalmıyor
                            .scaleEffect(targetedListID == list.id ? 1.05 : 1.0)
                            .shadow(color: targetedListID == list.id ? .indigo.opacity(0.4) : .clear,
                                    radius: targetedListID == list.id ? 8 : 0)
                            .animation(.spring(response: 0.2), value: targetedListID)
                    }
                    .buttonStyle(.plain)
                    // iOS ana ekranı tarzı basılı tutunca context menu
                    .contextMenu {
                        Button {
                            listToEdit = list
                        } label: {
                            Label("Düzenle", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            listToDelete = list
                            showDeleteConfirm = true
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                    }
                    .draggable(list.id.uuidString) {
                        ListGridCard(list: list)
                            .frame(width: 100)
                            .opacity(0.9)
                    }
                    .dropDestination(for: String.self) { items, _ in
                        targetedListID = nil
                        guard let sourceIDStr = items.first,
                              let sourceID = UUID(uuidString: sourceIDStr),
                              let sourceList = filteredLists.first(where: { $0.id == sourceID }),
                              sourceList.id != list.id else { return false }
                        swapSortOrder(source: sourceList, target: list)
                        return true
                    } isTargeted: { isTargeted in
                        withAnimation(.spring(response: 0.2)) {
                            targetedListID = isTargeted ? list.id : nil
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .animation(.spring(response: 0.3), value: filteredLists.map(\.id))
        }
    }

    // MARK: - List Creation with Duplicate Check

    private func tryCreateList() {
        let trimmed = newListName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty && trimmed.count <= LibraryList.maxNameLength else { return }

        // İsim çakışması kontrolü
        if lists.contains(where: { $0.name.lowercased() == trimmed.lowercased() }) {
            showDuplicateNameAlert = true
        } else {
            createList()
        }
    }

    private func createList() {
        let trimmed = newListName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty && trimmed.count <= LibraryList.maxNameLength else { return }
        let list = LibraryList(name: trimmed)
        list.sortOrder = (lists.map(\.sortOrder).max() ?? -1) + 1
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

    private func swapSortOrder(source: LibraryList, target: LibraryList) {
        let allLists = lists
        for (i, l) in allLists.enumerated() {
            if l.sortOrder == 0 && i != 0 { l.sortOrder = i }
        }
        let srcOrder = source.sortOrder
        source.sortOrder = target.sortOrder
        target.sortOrder = srcOrder
    }

    private func deleteList(_ list: LibraryList) {
        withAnimation { modelContext.delete(list) }
    }

    private func deleteLists(offsets: IndexSet) {
        withAnimation {
            let listsToDelete = offsets.map { filteredLists[$0] }
            for list in listsToDelete { modelContext.delete(list) }
        }
    }
}
