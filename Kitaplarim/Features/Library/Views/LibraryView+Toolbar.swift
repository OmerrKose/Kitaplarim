//
//  LibraryView+Toolbar.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

extension LibraryView {
    // MARK: - Toolbar Items
    @ToolbarContentBuilder
    var toolbarTrailingContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            LibraryDisplayMenu(viewModel: viewModel) {
                Section {
                    Button {
                        activeSheet = .customize
                    } label: {
                        Label("Ana Sayfayı Düzenle", systemImage: "slider.horizontal.3")
                    }
                }
            }

            LibraryFilterSortMenu(viewModel: viewModel)

            // Add Book Menu
            Menu {
                Button { activeSheet = .search } label: {
                    Label("Kitap Ara", systemImage: "magnifyingglass")
                }
                Button { requestCameraAndOpenScanner() } label: {
                    Label("Barkod Tara", systemImage: "barcode.viewfinder")
                }
                Button { activeSheet = .manualEntry } label: {
                    Label("Manuel Ekle", systemImage: "square.and.pencil")
                }
            } label: {
                Image(systemName: "plus")
                    .foregroundStyle(AppColors.primary)
            }
            .accessibilityLabel("Kitap Ekle")
        }
    }
}
