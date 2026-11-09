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
    @State private var syncService = LibrarySyncService.shared

    // Reordering working state
    @State private var workingLists: [LibraryList] = []
    @State private var selectedList: LibraryList? = nil

    // Reordering happens in edit mode
    @State private var editMode: EditMode = .inactive

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let issue = syncService.connectionIssue {
                    ConnectionStatusBanner(issue: issue)
                        .padding(.top, 8)
                        .padding(.bottom, 8)
                }

                Group {
                    if lists.isEmpty {
                        KitaplarimEmptyStateView(
                            title: "Liste Yok",
                            systemImage: "list.bullet.rectangle.portrait",
                            description: "Kütüphaneni düzenlemek için liste oluştur.",
                            actionTitle: "Liste Oluştur",
                            actionSystemImage: "plus"
                        ) {
                            viewModel.showCreateAlert = true
                        }
                    } else if viewModel.filteredLists(lists).isEmpty && !viewModel.searchText.isEmpty {
                        ContentUnavailableView.search(text: viewModel.searchText)
                    } else if editMode.isEditing {
                        ListsReorderView(
                            workingLists: $workingLists,
                            onMove: { source, destination in
                                workingLists.move(fromOffsets: source, toOffset: destination)
                                viewModel.persistOrder(workingLists, context: modelContext)
                            },
                            onDismiss: {
                                withAnimation {
                                    editMode = .inactive
                                }
                            }
                        )
                    } else if viewModel.isGridMode {
                        ListsGridView(
                            lists: displayedLists,
                            selectedList: $selectedList,
                            onEdit: { viewModel.listToEdit = $0 },
                            onAddBooks: { viewModel.listToAddBooks = $0 },
                            onStartReorder: {
                                withAnimation {
                                    workingLists = lists
                                    editMode = .active
                                }
                            },
                            onDelete: {
                                viewModel.listToDelete = $0
                                viewModel.showDeleteConfirm = true
                            }
                        )
                    } else {
                        ListsListView(
                            lists: displayedLists,
                            searchText: viewModel.searchText,
                            selectedList: $selectedList,
                            onEdit: { viewModel.listToEdit = $0 },
                            onAddBooks: { viewModel.listToAddBooks = $0 },
                            onStartReorder: {
                                withAnimation {
                                    workingLists = lists
                                    editMode = .active
                                }
                            },
                            onDelete: {
                                viewModel.listToDelete = $0
                                viewModel.showDeleteConfirm = true
                            }
                        )
                    }
                }
            }
            .paperBackground()
            .searchableIf(
                !editMode.isEditing,
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: "Liste veya kitap ara..."
            )
            // .automatic (not .visible) so a pushed ListDetailView can hide the tab bar itself
            .toolbar(editMode.isEditing ? .hidden : .automatic, for: .tabBar)
            .navigationDestination(item: $selectedList) { list in
                ListDetailView(list: list)
            }
            .navigationTitle("Listelerim")
            .navigationBarTitleDisplayMode(.inline)
            .transparentNavigationBar()
            .toolbar {
                if editMode.isEditing {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Bitti") {
                            withAnimation {
                                editMode = .inactive
                            }
                        }
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.primary)
                    }
                } else {
                    if !lists.isEmpty {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                withAnimation {
                                    workingLists = lists
                                    editMode = .active
                                }
                            } label: {
                                Image(systemName: "arrow.up.arrow.down")
                                    .font(.system(size: 17))
                                    .foregroundStyle(AppColors.primary)
                            }
                            .accessibilityLabel("Sırala")
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            viewModel.toggleGridMode()
                        } label: {
                            Image(systemName: viewModel.isGridMode ? "list.bullet" : "square.grid.2x2")
                                .font(.system(size: 17))
                                .foregroundStyle(AppColors.primary)
                        }
                        .accessibilityLabel(viewModel.isGridMode ? "Liste görünümüne geç" : "Izgara görünümüne geç")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            viewModel.showCreateAlert = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 17))
                                .foregroundStyle(AppColors.primary)
                        }
                        .accessibilityLabel("Yeni liste oluştur")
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
            .destructiveConfirmation(
                item: $viewModel.listToDelete,
                title: "Listeyi Sil",
                message: { (list: LibraryList) in "\"\(list.name)\" listesi kalıcı olarak silinecek." },
                confirmTitle: "Sil"
            ) { list in
                viewModel.deleteList(list, context: modelContext)
            }
            .sheet(item: $viewModel.listToEdit) { list in
                EditListView(list: list)
                    .appColorScheme()
            }
            .sheet(item: $viewModel.listToAddBooks) { list in
                BookSelectionView(list: list)
                    .appColorScheme()
            }
            .logViewAppearance("ListsView")
            .onChange(of: lists, initial: true) { _, newLists in
                if !editMode.isEditing {
                    workingLists = newLists
                }
            }
            .onChange(of: editMode) { _, newMode in
                if newMode.isEditing {
                    workingLists = lists
                }
            }
            .onDisappear {
                editMode = .inactive
            }
        }
    }

    private var displayedLists: [LibraryList] {
        viewModel.searchText.isEmpty ? lists : viewModel.filteredLists(lists)
    }
}

