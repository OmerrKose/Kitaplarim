//
//  LibraryOptionsMenus.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import SwiftUI

struct LibraryDisplayMenu<Extra: View>: View {
    @Bindable var viewModel: LibraryViewModel
    private let extra: Extra

    init(viewModel: LibraryViewModel, @ViewBuilder extra: () -> Extra) {
        self.viewModel = viewModel
        self.extra = extra()
    }

    var body: some View {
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
                        Label(mode.rawValue, systemImage: mode.icon)
                            .tag(mode)
                    }
                }
            }

            extra
        } label: {
            Image(systemName: viewModel.displayMode.icon)
                .foregroundStyle(AppColors.primary)
        }
        .accessibilityLabel("Görünüm")
    }
}

extension LibraryDisplayMenu where Extra == EmptyView {
    init(viewModel: LibraryViewModel) {
        self.init(viewModel: viewModel) { EmptyView() }
    }
}

struct LibraryFilterSortMenu: View {
    @Bindable var viewModel: LibraryViewModel

    var body: some View {
        Menu {
            Section("Sırala") {
                Picker("Sıralama", selection: $viewModel.sortOption) {
                    ForEach(LibraryViewModel.SortOption.allCases) { option in
                        Label(option.title, systemImage: option.icon)
                            .tag(option)
                    }
                }
            }

            Section("Filtrele") {
                Picker("Okuma Durumu", selection: $viewModel.selectedStatus) {
                    Label("Tüm Durumlar", systemImage: "line.3.horizontal.decrease")
                        .tag(nil as ReadingStatus?)
                    ForEach(ReadingStatus.allCases) { status in
                        Label(status.localizedKey, systemImage: status.icon)
                            .tag(status as ReadingStatus?)
                    }
                }
                Toggle(isOn: $viewModel.showOnlyLoaned) {
                    Label("Ödünçte", systemImage: "arrow.right.circle")
                }
            }
        } label: {
            let isFiltered = viewModel.isFiltered
            Image(systemName: isFiltered ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                .foregroundStyle(AppColors.primary)
                .opacity(isFiltered ? 1.0 : 0.7)
        }
        .accessibilityLabel("Filtrele ve Sırala")
    }
}
