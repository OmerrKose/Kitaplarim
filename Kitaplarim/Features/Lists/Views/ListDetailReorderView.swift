//
//  ListDetailReorderView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct ListDetailReorderView: View {
    @Binding var workingBooks: [Book]
    var onMove: (IndexSet, Int) -> Void
    var onDismiss: () -> Void

    var body: some View {
        List {
            ForEach(workingBooks) { book in
                HStack(spacing: AppSpacing.sm) {
                    LibraryBookRow(book: book, searchText: "")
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
