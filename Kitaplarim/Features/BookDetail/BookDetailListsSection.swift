//
//  BookDetailListsSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import SwiftUI
import SwiftData

struct BookDetailListsSection: View {
    @Bindable var book: Book
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \LibraryList.name) private var allLists: [LibraryList]

    @State private var showNewListAlert = false
    @State private var newListName = ""

    private var containingLists: [LibraryList] {
        (book.lists ?? []).sorted(by: { $0.name.localizedCompare($1.name) == .orderedAscending })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Listelerde")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(AppColors.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)

            if containingLists.isEmpty {
                HStack(spacing: AppSpacing.sm) {
                    addToListChip

                    Text("Henüz bir listeye eklenmedi.")
                        .font(.subheadline)
                        .foregroundStyle(AppColors.secondaryText)
                }
                .padding(.vertical, 2)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(containingLists) { list in
                            NavigationLink(destination: ListDetailView(list: list)) {
                                HStack(spacing: 6) {
                                    let listColor = list.hexColor.flatMap { Color(hex: $0) } ?? AppColors.primary
                                    Image(systemName: list.symbolName)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(listColor)
                                    Text(list.name)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AppColors.primaryText)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(AppColors.card)
                                .clipShape(Capsule())
                                .appCapsuleBorder(color: AppColors.border.opacity(0.7))
                                .appShadow(AppShadow.subtle)
                            }
                            .buttonStyle(.plain)
                        }

                        addToListChip
                    }
                    .padding(.vertical, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .alert("Yeni Liste Oluştur", isPresented: $showNewListAlert) {
            TextField("Liste Adı", text: $newListName)
            Button("İptal", role: .cancel) { newListName = "" }
            Button("Ekle") {
                let trimmed = newListName.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { return }
                let newList = LibraryList(name: trimmed)
                modelContext.insert(newList)
                toggleList(newList)
                newListName = ""
            }
            .disabled(newListName.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private var addToListChip: some View {
        Menu {
            if allLists.isEmpty {
                Button {
                    showNewListAlert = true
                } label: {
                    Label("Yeni Liste Oluştur...", systemImage: "plus")
                }
            } else {
                ForEach(allLists) { list in
                    let isInList = book.lists?.contains(where: { $0.id == list.id }) ?? false
                    Button {
                        toggleList(list)
                    } label: {
                        Label(list.name, systemImage: isInList ? "checkmark" : list.symbolName)
                    }
                }

                Divider()

                Button {
                    showNewListAlert = true
                } label: {
                    Label("Yeni Liste Oluştur...", systemImage: "plus")
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .bold))
                Text("Listeye Ekle")
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(AppColors.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(AppColors.primary.opacity(0.12))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(AppColors.primary.opacity(0.25), lineWidth: 1)
            )
        }
    }

    private func toggleList(_ list: LibraryList) {
        ListMembership.toggle(book: book, in: list, in: modelContext)
    }
}
