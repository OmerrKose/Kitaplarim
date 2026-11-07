//
//  ListsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ListsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \LibraryList.sortOrder) private var lists: [LibraryList]
    
    @State private var viewModel = ListsViewModel()
    @State private var syncService = LibrarySyncService.shared

    // Live reordering working state
    @State private var workingLists: [LibraryList] = []
    @State private var draggingList: LibraryList? = nil

    // Reordering happens only in edit mode, so a long press opens the context menu instead of
    // lifting the row for a drag (the lifted row showed square dark corners).
    @State private var editMode: EditMode = .inactive
    private let gridColumns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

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
                    ContentUnavailableView {
                        Label {
                            Text("Liste Yok")
                                .font(AppTypography.title3)
                                .foregroundStyle(AppColors.textPrimary)
                        } icon: {
                            Image(systemName: "list.bullet.rectangle.portrait")
                                .font(.system(size: 52))
                                .foregroundStyle(AppColors.primary.opacity(0.7))
                        }
                    } description: {
                        Text("Kütüphaneni düzenlemek için liste oluştur.")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                    } actions: {
                        Button {
                            viewModel.showCreateAlert = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "plus")
                                Text("Liste Oluştur")
                            }
                            .font(.system(size: 15, weight: .semibold))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(AppColors.primaryFill)
                            .foregroundStyle(AppColors.onPrimaryFill)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.button))
                        }
                        .buttonStyle(.plain)
                    }
                } else if viewModel.filteredLists(lists).isEmpty && !viewModel.searchText.isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                } else if viewModel.isGridMode {
                    gridScrollView
                } else if editMode.isEditing {
                    reorderScrollView
                } else {
                    List {
                        ForEach(viewModel.filteredLists(lists)) { list in
                            NavigationLink(destination: ListDetailView(list: list)) {
                                ListRow(list: list, highlightText: viewModel.searchText)
                            }
                            .listRowBackground(AppColors.card)
                            .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            .contextMenu {
                                listContextMenu(for: list)
                            } preview: {
                                ListRow(list: list, highlightText: "")
                                    .padding(.horizontal, AppSpacing.md)
                                    .padding(.vertical, AppSpacing.sm)
                                    .frame(width: 340)
                                    .background(AppColors.card)
                                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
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
                                .tint(AppColors.primary)
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                    .transparentNavigationBar()
                }
                }
            }
            .paperBackground()
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: "Liste veya kitap ara..."
            )
            .navigationTitle("Listelerim")
            .navigationBarTitleDisplayMode(.inline)
            .transparentNavigationBar()
            .toolbar {
                if editMode.isEditing {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Bitti") {
                            withAnimation {
                                editMode = .inactive
                                draggingList = nil
                            }
                        }
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.primary)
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
                    .appColorScheme()
            }
            .sheet(item: $viewModel.listToAddBooks) { list in
                BookSelectionView(list: list)
                    .appColorScheme()
            }
            .logViewAppearance("ListsView")
            .onChange(of: lists, initial: true) { _, newLists in
                if draggingList == nil {
                    workingLists = newLists
                }
            }
            .onChange(of: editMode) { _, newMode in
                if !newMode.isEditing {
                    draggingList = nil
                }
            }
        }
    }

    private var displayedLists: [LibraryList] {
        viewModel.searchText.isEmpty ? workingLists : viewModel.filteredLists(workingLists)
    }

    // MARK: - Grid

    private var gridScrollView: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 12) {
                ForEach(displayedLists) { list in
                    NavigationLink(destination: ListDetailView(list: list)) {
                        ListGridCard(list: list)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .opacity(draggingList?.id == list.id ? 0.35 : 1.0)
                    }
                    .buttonStyle(.plain)
                    .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                    .contextMenu {
                        listContextMenu(for: list, allowsReorder: false)
                    }
                    .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                    .onDrag {
                        draggingList = list
                        return NSItemProvider(object: list.id.uuidString as NSString)
                    } preview: {
                        ListGridCard(list: list)
                            .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                    }
                    .onDrop(
                        of: [.text],
                        delegate: ReorderDropDelegate(
                            item: list,
                            items: $workingLists,
                            draggingItem: $draggingList,
                            onCommit: { updated in
                                viewModel.persistOrder(updated, context: modelContext)
                            }
                        )
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .animation(.snappy, value: workingLists.map(\.id))
        }
        .onDrop(
            of: [.text],
            delegate: ReorderDropDelegate(
                items: $workingLists,
                draggingItem: $draggingList,
                onCommit: { updated in
                    viewModel.persistOrder(updated, context: modelContext)
                }
            )
        )
        .transparentNavigationBar()
    }

    // MARK: - Reorder (list mode)

    private var reorderScrollView: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(displayedLists) { list in
                    reorderRow(list)
                        .opacity(draggingList?.id == list.id ? 0.35 : 1.0)
                        .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                        .onDrag {
                            draggingList = list
                            return NSItemProvider(object: list.id.uuidString as NSString)
                        } preview: {
                            reorderRow(list)
                                .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                        }
                        .onDrop(
                            of: [.text],
                            delegate: ReorderDropDelegate(
                                item: list,
                                items: $workingLists,
                                draggingItem: $draggingList,
                                onCommit: { updated in
                                    viewModel.persistOrder(updated, context: modelContext)
                                }
                            )
                        )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .animation(.snappy, value: workingLists.map(\.id))
        }
        .onDrop(
            of: [.text],
            delegate: ReorderDropDelegate(
                items: $workingLists,
                draggingItem: $draggingList,
                onCommit: { updated in
                    viewModel.persistOrder(updated, context: modelContext)
                }
            )
        )
        .transparentNavigationBar()
    }

    private func reorderRow(_ list: LibraryList) -> some View {
        HStack(spacing: AppSpacing.sm) {
            ListRow(list: list, highlightText: "")
            Image(systemName: "line.3.horizontal")
                .font(.body.weight(.semibold))
                .foregroundStyle(AppColors.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
        .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Sırasını değiştirmek için basılı tutup sürükleyin")
    }

    // MARK: - Context Menu

    @ViewBuilder
    private func listContextMenu(for list: LibraryList, allowsReorder: Bool = true) -> some View {
        Button {
            viewModel.listToEdit = list
        } label: {
            Label("Düzenle", systemImage: "pencil")
        }
        Button {
            viewModel.listToAddBooks = list
        } label: {
            Label("Kitap Ekle", systemImage: "plus.rectangle.on.rectangle")
        }
        if allowsReorder {
            Button {
                withAnimation { editMode = .active }
            } label: {
                Label("Sırala", systemImage: "arrow.up.arrow.down")
            }
        }
        Divider()
        Button(role: .destructive) {
            viewModel.listToDelete = list
            viewModel.showDeleteConfirm = true
        } label: {
            Label("Sil", systemImage: "trash")
        }
    }

    // Methods delegated to ViewModel
}
