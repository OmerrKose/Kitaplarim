//
//  ReorderableCardList.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import SwiftUI

struct ReorderableCardList<Item: Identifiable, Row: View>: View {
    @Binding var items: [Item]
    /// Called with the new order after every drag move.
    var onReorder: ([Item]) -> Void
    var onDismiss: () -> Void
    @ViewBuilder var row: (Item) -> Row

    var body: some View {
        List {
            ForEach(items) { item in
                HStack(spacing: AppSpacing.sm) {
                    row(item)
                }
                .listCardRowStyle()
                .accessibilityElement(children: .combine)
                .listReorderRowStyle()
            }
            .onMove { source, destination in
                items.move(fromOffsets: source, toOffset: destination)
                onReorder(items)
            }

            ListReorderDismissArea(onDismiss: onDismiss)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, .constant(.active))
    }
}
