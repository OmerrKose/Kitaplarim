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
                    } else if editMode.isEditing {
                        reorderListView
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

    // MARK: - Reorder Mode

    private var reorderListView: some View {
        List {
            ForEach(workingLists) { list in
                listRowCard(list, isReordering: true)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                    .deleteDisabled(true)
            }
            .onMove { source, destination in
                workingLists.move(fromOffsets: source, toOffset: destination)
                viewModel.persistOrder(workingLists, context: modelContext)
            }

            Color.clear
                .frame(height: 80)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets())
                .deleteDisabled(true)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation {
                        editMode = .inactive
                    }
                }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, .constant(.active))
    }

    // MARK: - Grid

    private var gridScrollView: some View {
        ScrollView {
            VStack(spacing: 0) {
                LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 12) {
                    ForEach(displayedLists) { list in
                        ListGridCard(list: list)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .contentShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            .onTapGesture {
                                selectedList = list
                            }
                            .accessibilityAddTraits(.isButton)
                            .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            .contextMenu {
                                listContextMenu(for: list)
                            }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                Spacer(minLength: 40)
            }
            .frame(maxWidth: .infinity, minHeight: 400, alignment: .top)
        }
        .transparentNavigationBar()
    }

    // MARK: - List Mode

    private var listScrollView: some View {
        ScrollView {
            VStack(spacing: 0) {
                LazyVStack(spacing: 10) {
                    ForEach(displayedLists) { list in
                        listRowCard(list, isReordering: false)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                Spacer(minLength: 40)
            }
            .frame(maxWidth: .infinity, minHeight: 400, alignment: .top)
        }
        .transparentNavigationBar()
    }

    @ViewBuilder
    private func listRowCard(_ list: LibraryList, isReordering: Bool) -> some View {
        let content = HStack(spacing: AppSpacing.sm) {
            ListRow(list: list, highlightText: isReordering ? "" : viewModel.searchText)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )

        if isReordering {
            content
                .accessibilityElement(children: .combine)
        } else {
            content
                .contentShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                .onTapGesture {
                    selectedList = list
                }
                .accessibilityAddTraits(.isButton)
                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                .contextMenu {
                    listContextMenu(for: list)
                }
                .accessibilityElement(children: .combine)
        }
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
            withAnimation {
                workingLists = lists
                editMode = .active
            }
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
}
