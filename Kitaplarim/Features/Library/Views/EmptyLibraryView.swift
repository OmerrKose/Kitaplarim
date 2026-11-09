//
//  EmptyLibraryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct EmptyLibraryView: View {
    var onSearch: () -> Void
    var onScan: () -> Void
    var onManualEntry: () -> Void

    var body: some View {
        KitaplarimEmptyStateView(
            title: "Kütüphaneniz Henüz Boş",
            systemImage: "books.vertical.fill",
            description: "Arama yaparak, barkod tarayarak veya elle kütüphanenize ilk kitabınızı ekleyebilirsiniz."
        ) {
            Menu {
                Button(action: onSearch) {
                    Label("Kitap Ara", systemImage: "magnifyingglass")
                }
                Button(action: onScan) {
                    Label("Barkod Tara", systemImage: "barcode.viewfinder")
                }
                Button(action: onManualEntry) {
                    Label("Manuel Ekle", systemImage: "square.and.pencil")
                }
            } label: {
                EmptyStateActionLabel(title: "Kitap Ekle", systemImage: "plus")
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 40)
    }
}
