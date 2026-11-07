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
    @State private var activeDragID: UUID? = nil
    @State private var selectedList: LibraryList? = nil
    @State private var listRowWidth: CGFloat = 0
    @State private var gridCardSize: CGSize = .zero

    // Reordering happens in edit mode (or via drag)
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
                } else {
                    listScrollView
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
                                draggingList = nil
                                activeDragID = nil
                            }
                        }
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.primary)
                    }
                } else {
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
                    activeDragID = nil
                }
            }
            .onDisappear {
                draggingList = nil
                activeDragID = nil
                editMode = .inactive
            }
        }
    }

    private var displayedLists: [LibraryList] {
        viewModel.searchText.isEmpty ? workingLists : viewModel.filteredLists(workingLists)
    }

    // MARK: - Grid

    private var gridScrollView: some View {
        ScrollView {
            VStack(spacing: 0) {
                LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 12) {
                    ForEach(displayedLists) { list in
                        ListGridCard(list: list)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .onGeometryChange(for: CGSize.self) { proxy in
                                proxy.size
                            } action: { newSize in
                                gridCardSize = newSize
                            }
                            .opacity(activeDragID == list.id ? 0 : 1.0)
                            .contentShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            .onTapGesture {
                                if !editMode.isEditing {
                                    selectedList = list
                                }
                            }
                            .accessibilityAddTraits(.isButton)
                            .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            .contextMenuIf(!editMode.isEditing) {
                                listContextMenu(for: list)
                            }
                            .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            .onDrag {
                                draggingList = list
                                let provider = NSItemProvider(object: list.id.uuidString as NSString)
                                provider.attachCleanupToken {
                                    if draggingList?.id == list.id { draggingList = nil }
                                    if activeDragID == list.id { activeDragID = nil }
                                }
                                return provider
                            } preview: {
                                ListGridCard(list: list)
                                    .frame(
                                        width: gridCardSize.width > 0 ? gridCardSize.width : nil,
                                        height: gridCardSize.height > 0 ? gridCardSize.height : nil
                                    )
                                    .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            }
                            .onDrop(
                                of: [.text],
                                delegate: ReorderDropDelegate(
                                    item: list,
                                    items: $workingLists,
                                    draggingItem: $draggingList,
                                    activeDragID: $activeDragID,
                                    onStart: {
                                        editMode = .active
                                    },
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

                Spacer(minLength: 40)
            }
            .frame(maxWidth: .infinity, minHeight: 400, alignment: .top)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if editMode.isEditing {
                withAnimation {
                    editMode = .inactive
                    draggingList = nil
                    activeDragID = nil
                }
            }
        }
        .onDrop(
            of: [.text],
            delegate: ReorderDropDelegate(
                items: $workingLists,
                draggingItem: $draggingList,
                activeDragID: $activeDragID,
                onCommit: { updated in
                    viewModel.persistOrder(updated, context: modelContext)
                }
            )
        )
        .transparentNavigationBar()
    }

    // MARK: - List Mode

    private var listScrollView: some View {
        ScrollView {
            VStack(spacing: 0) {
                LazyVStack(spacing: 10) {
                    ForEach(displayedLists) { list in
                        listRowCard(list)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .animation(.snappy, value: workingLists.map(\.id))

                Spacer(minLength: 40)
            }
            .frame(maxWidth: .infinity, minHeight: 400, alignment: .top)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if editMode.isEditing {
                withAnimation {
                    editMode = .inactive
                    draggingList = nil
                    activeDragID = nil
                }
            }
        }
        .onDrop(
            of: [.text],
            delegate: ReorderDropDelegate(
                items: $workingLists,
                draggingItem: $draggingList,
                activeDragID: $activeDragID,
                onCommit: { updated in
                    viewModel.persistOrder(updated, context: modelContext)
                }
            )
        )
        .transparentNavigationBar()
    }

    private func listRowCard(_ list: LibraryList) -> some View {
        HStack(spacing: AppSpacing.sm) {
            ListRow(list: list, highlightText: editMode.isEditing ? "" : viewModel.searchText)
            if editMode.isEditing {
                Image(systemName: "line.3.horizontal")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppColors.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            listRowWidth = newWidth
        }
        .opacity(activeDragID == list.id ? 0 : 1.0)
        .contentShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .onTapGesture {
            if !editMode.isEditing {
                selectedList = list
            }
        }
        .accessibilityAddTraits(.isButton)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .contextMenuIf(!editMode.isEditing) {
            listContextMenu(for: list)
        }
        .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .onDrag {
            draggingList = list
            let provider = NSItemProvider(object: list.id.uuidString as NSString)
            provider.attachCleanupToken {
                if draggingList?.id == list.id { draggingList = nil }
                if activeDragID == list.id { activeDragID = nil }
            }
            return provider
        } preview: {
            listPreviewRow(list, width: listRowWidth)
                .contentShape(.dragPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        }
        .onDrop(
            of: [.text],
            delegate: ReorderDropDelegate(
                item: list,
                items: $workingLists,
                draggingItem: $draggingList,
                activeDragID: $activeDragID,
                onStart: {
                    editMode = .active
                },
                onCommit: { updated in
                    viewModel.persistOrder(updated, context: modelContext)
                }
            )
        )
        .accessibilityElement(children: .combine)
        .accessibilityHint(editMode.isEditing ? "Sırasını değiştirmek için basılı tutup sürükleyin" : "")
    }

    private func listPreviewRow(_ list: LibraryList, width: CGFloat) -> some View {
        HStack(spacing: AppSpacing.sm) {
            ListRow(list: list, highlightText: "")
            Image(systemName: "line.3.horizontal")
                .font(.body.weight(.semibold))
                .foregroundStyle(AppColors.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .frame(width: width > 0 ? width : nil)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
    }

    // MARK: - Context Menu

    @ViewBuilder
    private func listContextMenu(for list: LibraryList) -> some View {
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
        Button {
            withAnimation { editMode = .active }
        } label: {
            Label("Sırala", systemImage: "arrow.up.arrow.down")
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
