//
//  ContentView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

enum AppTab: Int, Hashable {
    case library = 0
    case lists = 1
    case settings = 2
    case search = 3
}

struct ContentView: View {
    @AppStorage("selectedTab") var selectedTab: AppTab = .library
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @State private var showSplash = true

    private var preferredColorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                Tab("Library", systemImage: "books.vertical", value: AppTab.library) {
                    LibraryView()
                }
                Tab("Lists", systemImage: "list.bullet.rectangle", value: AppTab.lists) {
                    ListsView()
                }
                Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                    SettingsView()
                }
                Tab("Search", systemImage: "magnifyingglass", value: AppTab.search, role: .search) {
                    NavigationStack {
                        BookSearchView()
                    }
                }
            }
            .preferredColorScheme(preferredColorScheme)

            if showSplash {
                SplashView(isVisible: $showSplash)
                    .zIndex(999)
                    .transition(.opacity)
            }
        }
        .logViewAppearance("ContentView")
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Book.self, LibraryList.self], inMemory: true)
}
