//
//  ListsListView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct ListsListView: View {
    let lists: [LibraryList]
    let searchText: String
    @Binding var selectedList: LibraryList?
    var onEdit: (LibraryList) -> Void
    var onAddBooks: (LibraryList) -> Void
    var onStartReorder: () -> Void
    var onDelete: (LibraryList) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LazyVStack(spacing: 10) {
                    ForEach(lists) { list in
                        HStack(spacing: AppSpacing.sm) {
                            ListRow(list: list, highlightText: searchText)
                        }
                        .listCardRowStyle()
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
                        .accessibilityElement(children: .combine)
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
