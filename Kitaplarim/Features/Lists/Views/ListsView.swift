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
        let shownLists = viewModel.filteredLists(lists)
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
                    } else if shownLists.isEmpty && !viewModel.searchText.isEmpty {
                        ContentUnavailableView.search(text: viewModel.searchText)
                    } else if editMode.isEditing {
                        ReorderableCardList(
                            items: $workingLists,
                            onReorder: { viewModel.persistOrder($0, context: modelContext) },
                            onDismiss: {
                                withAnimation(AppAnimation.easeOut) {
                                    editMode = .inactive
                                }
                            }
                        ) { list in
                            ListRow(list: list, highlightText: "")
                        }
                    } else if viewModel.isGridMode {
                        ListsGridView(
                            lists: shownLists,
                            selectedList: $selectedList,
                            onEdit: { viewModel.listToEdit = $0 },
                            onAddBooks: { viewModel.listToAddBooks = $0 },
                            onStartReorder: {
                                withAnimation(AppAnimation.easeOut) {
                                    workingLists = lists
                                    editMode = .active
                                }
                            },
                            onDelete: { viewModel.listToDelete = $0 }
                        )
                    } else {
                        ListsListView(
                            lists: shownLists,
                            searchText: viewModel.searchText,
                            selectedList: $selectedList,
                            onEdit: { viewModel.listToEdit = $0 },
                            onAddBooks: { viewModel.listToAddBooks = $0 },
                            onStartReorder: {
                                withAnimation(AppAnimation.easeOut) {
                                    workingLists = lists
                                    editMode = .active
                                }
                            },
                            onDelete: { viewModel.listToDelete = $0 }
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
            #if DEBUG
            .task {
                switch DebugRoute.current {
                case "list":
                    selectedList = lists.max { $0.safeBooks.count < $1.safeBooks.count }
                case "emptyList":
                    if let empty = lists.first(where: { $0.safeBooks.isEmpty }) {
                        selectedList = empty
                    } else {
                        let empty = LibraryList(name: "Boş Liste")
                        modelContext.insert(empty)
                        selectedList = empty
                    }
                default:
                    break
                }
            }
            #endif
            .navigationTitle("Listelerim")
            .navigationBarTitleDisplayMode(.inline)
            .transparentNavigationBar()
            .toolbar {
                if editMode.isEditing {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Bitti") {
                            withAnimation(AppAnimation.easeOut) {
                                editMode = .inactive
                            }
                        }
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.primary)
                    }
                } else {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            if !lists.isEmpty {
                                Button {
                                    withAnimation(AppAnimation.easeOut) {
                                        workingLists = lists
                                        editMode = .active
                                    }
                                } label: {
                                    Label("Sırala", systemImage: "arrow.up.arrow.down")
                                }
                            }

                            Picker("Görünüm", selection: Binding(
                                get: { viewModel.isGridMode },
                                set: { isGrid in
                                    if isGrid != viewModel.isGridMode {
                                        viewModel.toggleGridMode()
                                    }
                                }
                            )) {
                                Label("Liste", systemImage: "list.bullet").tag(false)
                                Label("Izgara", systemImage: "square.grid.2x2").tag(true)
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .foregroundStyle(AppColors.primary)
                        }
                        .accessibilityLabel("Seçenekler")
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            viewModel.showCreateAlert = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 17, weight: .semibold))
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
}

