//
//  ListsReorderView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct ListsReorderView: View {
    @Binding var workingLists: [LibraryList]
    var onMove: (IndexSet, Int) -> Void
    var onDismiss: () -> Void

    var body: some View {
        List {
            ForEach(workingLists) { list in
                HStack(spacing: AppSpacing.sm) {
                    ListRow(list: list, highlightText: "")
                }
                .listCardRowStyle()
                .accessibilityElement(children: .combine)
                .listReorderRowStyle()
            }
            .onMove(perform: onMove)

            ListReorderDismissArea(onDismiss: onDismiss)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, .constant(.active))
    }
}
