//
//  SearchLibraryResultsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

struct SearchLibraryResultsView: View {
    let results: [Book]
    let searchText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Kütüphanende", count: results.count)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            VStack(spacing: 0) {
                ForEach(Array(results.enumerated()), id: \.element.id) { index, book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        LibraryBookRow(book: book, searchText: searchText)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)

                    if index < results.count - 1 {
                        Divider()
                            .padding(.leading, 82)
                    }
                }
            }
            .background(AppColors.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
            .appSubtleBorder(radius: AppRadius.card)
            .padding(.horizontal, 16)
        }
    }
}
