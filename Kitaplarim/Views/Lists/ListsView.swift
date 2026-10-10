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
    
    @State private var viewModel = ListsViewModel()

    // Drag-and-drop state (grid only) — artık sadece drop hedefi vurgulanıyor
    @State private var targetedListID: UUID? = nil

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isGridMode {
                    gridScrollView
                } else {
                    List {
                        ForEach(viewModel.filteredLists(lists)) { list in
                            NavigationLink(destination: ListDetailView(list: list)) {
                                ListRow(list: list, highlightText: viewModel.searchText)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    viewModel.listToDelete = list
                                    viewModel.showDeleteConfirm = true
                                } label: {
                                    Label("Sil", systemImage: "trash")
                                }
                                Button {
                                    viewModel.listToEdit = list
                                } label: {
                                    Label("Düzenle", systemImage: "pencil")
                                }
                                .tint(AppColors.accent)
                            }
                        }
                        .onMove { source, destination in
                            viewModel.moveLists(lists, from: source, to: destination)
                        }
                    }
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Liste veya kitap ara...")
            .navigationTitle("Listelerim")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.toggleGridMode()
                    } label: {
                        Image(systemName: viewModel.isGridMode ? "list.bullet" : "square.grid.3x3")
                            .font(.system(size: 17))
                            .foregroundStyle(AppColors.primary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.showCreateAlert = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17))
                            .foregroundStyle(AppColors.primary)
                    }
                }
            }
            // Yeni liste oluşturma alert
            .alert("Yeni Liste", isPresented: $viewModel.showCreateAlert) {
                TextField("Liste Adı", text: $viewModel.newListName)
                Button("İptal", role: .cancel) { viewModel.newListName = "" }
                Button("Oluştur") { viewModel.tryCreateList(existingLists: lists, context: modelContext) }
                    .disabled(viewModel.newListName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            // Aynı isimde liste çakışma uyarısı
            .alert("Liste Zaten Var", isPresented: $viewModel.showDuplicateNameAlert) {
                Button("İptal", role: .cancel) { viewModel.newListName = "" }
                Button("Yine de Oluştur") { viewModel.createList(existingLists: lists, context: modelContext) }
            } message: {
                Text("\"\(viewModel.newListName)\" adında bir liste zaten mevcut. Yine de oluşturmak ister misiniz?")
            }
            // Silme onayı
            .alert("Listeyi Sil", isPresented: $viewModel.showDeleteConfirm) {
                Button("İptal", role: .cancel) { viewModel.listToDelete = nil }
                Button("Sil", role: .destructive) {
                    if let list = viewModel.listToDelete { viewModel.deleteList(list, context: modelContext) }
                    viewModel.listToDelete = nil
                }
            } message: {
                Text("\"\(viewModel.listToDelete?.name ?? "")\" listesi kalıcı olarak silinecek.")
            }
            .sheet(item: $viewModel.listToEdit) { list in
                EditListView(list: list)
            }
            .overlay {
                if lists.isEmpty {
                    ContentUnavailableView {
                        Label {
                            Text("Liste Yok")
                        } icon: {
                            if #available(iOS 17.0, *) {
                                Image(systemName: "list.bullet.rectangle.portrait")
                                    .font(.system(size: 56))
                                    .foregroundStyle(.tertiary)
                                    .symbolEffect(.wiggle.byLayer, options: .repeating.speed(0.4))
                            } else {
                                Image(systemName: "list.bullet.rectangle.portrait")
                                    .font(.system(size: 56))
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    } description: {
                        Text("Kütüphaneni düzenlemek için liste oluştur.")
                    }
                } else if viewModel.filteredLists(lists).isEmpty && !viewModel.searchText.isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                }
            }
            .logViewAppearance("ListsView")
        }
    }

    // MARK: - Grid

    private var gridScrollView: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 12) {
                ForEach(viewModel.filteredLists(lists)) { list in
                    NavigationLink(destination: ListDetailView(list: list)) {
                        ListGridCard(list: list)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            // Sadece drop hedefi büyüyor — kaynak gri kalmıyor
                            .scaleEffect(targetedListID == list.id ? 1.05 : 1.0)
                            .shadow(color: targetedListID == list.id ? AppColors.accent.opacity(0.35) : .clear,
                                    radius: targetedListID == list.id ? 8 : 0)
                            .animation(.spring(response: 0.2), value: targetedListID)
                    }
                    .buttonStyle(.plain)
                    // iOS ana ekranı tarzı basılı tutunca context menu
                    .contextMenu {
                        Button {
                            viewModel.listToEdit = list
                        } label: {
                            Label("Düzenle", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            viewModel.listToDelete = list
                            viewModel.showDeleteConfirm = true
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
                              let sourceList = viewModel.filteredLists(lists).first(where: { $0.id == sourceID }),
                              sourceList.id != list.id else { return false }
                        viewModel.swapSortOrder(source: sourceList, target: list, in: lists)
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
            .animation(.spring(response: 0.3), value: viewModel.filteredLists(lists).map(\.id))
        }
    }

    // Methods delegated to ViewModel
}
