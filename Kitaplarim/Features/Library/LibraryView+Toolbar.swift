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
            // Consolidated View, Group, Sort & Filter Menu
            Menu {
                Section("Görünüm") {
                    Picker("Görünüm", selection: $viewModel.displayMode) {
                        ForEach(LibraryViewModel.DisplayMode.allCases) { mode in
                            Label(mode.rawValue, systemImage: mode.icon)
                                .tag(mode)
                        }
                    }
                }

                Section("Grupla") {
                    Picker("Gruplama", selection: $viewModel.groupingMode) {
                        ForEach(LibraryViewModel.GroupingMode.allCases) { mode in
                            Label(mode.rawValue, systemImage: modeIcon(for: mode))
                                .tag(mode)
                        }
                    }
                }

                Section("Sırala") {
                    Picker("Sıralama", selection: $viewModel.sortOption) {
                        ForEach(LibraryViewModel.SortOption.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                }

                Section("Filtrele") {
                    Picker("Okuma Durumu", selection: $viewModel.selectedStatus) {
                        Text("Tüm Durumlar").tag(nil as ReadingStatus?)
                        ForEach(ReadingStatus.allCases) { status in
                            Label(status.localizedKey, systemImage: status.icon)
                                .tag(status as ReadingStatus?)
                        }
                    }
                    Toggle(isOn: $viewModel.showOnlyLoaned) {
                        Label("Ödünçte", systemImage: "arrow.right.circle")
                    }
                }

                Section {
                    Button {
                        activeSheet = .customize
                    } label: {
                        Label("Ana Sayfayı Düzenle", systemImage: "slider.horizontal.3")
                    }
                }
            } label: {
                let isModified = viewModel.isFiltered || viewModel.groupingMode != .all
                Image(systemName: isModified ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    .foregroundStyle(AppColors.primary)
                    .opacity(isModified ? 1.0 : 0.7)
            }
            .accessibilityLabel("Filtrele ve Sırala")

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
