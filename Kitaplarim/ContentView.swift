//
//  ContentView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @AppStorage("selectedTab") var selectedTab: Int = 0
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
                Tab("Library", systemImage: "books.vertical", value: 0) {
                    LibraryView()
                }
                Tab("Lists", systemImage: "list.bullet.rectangle", value: 1) {
                    ListsView()
                }
                Tab("Settings", systemImage: "gearshape", value: 2) {
                    SettingsView()
                }
                Tab("Search", systemImage: "magnifyingglass", value: 3, role: .search) {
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
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Book.self, LibraryList.self], inMemory: true)
}
