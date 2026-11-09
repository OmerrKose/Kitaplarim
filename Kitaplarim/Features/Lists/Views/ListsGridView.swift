//
//  ListsGridView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct ListsGridView: View {
    let lists: [LibraryList]
    @Binding var selectedList: LibraryList?
    var onEdit: (LibraryList) -> Void
    var onAddBooks: (LibraryList) -> Void
    var onStartReorder: () -> Void
    var onDelete: (LibraryList) -> Void

    private let gridColumns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 12) {
                    ForEach(lists) { list in
                        ListGridCard(list: list)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .contentShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            .onTapGesture {
                                selectedList = list
                            }
                            .accessibilityAddTraits(.isButton)
                            .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                            .contextMenu {
                                ListsContextMenu(
                                    list: list,
                                    onEdit: { onEdit(list) },
                                    onAddBooks: { onAddBooks(list) },
                                    onStartReorder: onStartReorder,
                                    onDelete: { onDelete(list) }
                                )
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
}
