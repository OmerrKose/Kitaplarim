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
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @AppStorage("selectedTab") var selectedTab: AppTab = .library
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @Query private var allBooks: [Book]
    @State private var deepLinkedBook: Book?
    @State private var showAnalyticsSheet = false
    private var preferredColorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }

    var body: some View {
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
        .sheet(item: $deepLinkedBook) { book in
            NavigationStack {
                BookDetailView(book: book)
            }
        }
        .sheet(isPresented: $showAnalyticsSheet) {
            DetailedAnalyticsSheet()
        }
        .onOpenURL { url in
            handleDeepLink(url)
        }
        .onAppear {
            WidgetDataSyncService.shared.reconcileFromWidget(books: allBooks)
            WidgetDataSyncService.shared.sync(books: allBooks)
            Task {
                await LibrarySyncService.shared.sync(books: allBooks, context: modelContext)
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                WidgetDataSyncService.shared.reconcileFromWidget(books: allBooks)
                WidgetDataSyncService.shared.sync(books: allBooks)
                Task {
                    await LibrarySyncService.shared.sync(books: allBooks, context: modelContext)
                }
            } else if newPhase == .background || newPhase == .inactive {
                WidgetDataSyncService.shared.syncImmediately(books: allBooks)
            }
        }
        .onChange(of: allBooks.widgetFingerprint) { _, _ in
            WidgetDataSyncService.shared.sync(books: allBooks)
            Task {
                await LibrarySyncService.shared.sync(books: allBooks, context: modelContext)
            }
        }
        .logViewAppearance("ContentView")
    }

    // MARK: - Deep Link Handler
    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "kitaplarim" else { return }

        switch url.host {
        case "book":
            let bookIdString = url.lastPathComponent
            if let uuid = UUID(uuidString: bookIdString),
               let matched = allBooks.first(where: { $0.id == uuid }) {
                deepLinkedBook = matched
            }
        case "stats":
            showAnalyticsSheet = true
        case "library", "quotes":
            selectedTab = .library
        case "search", "scanner":
            selectedTab = .search
        default:
            break
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Book.self, LibraryList.self], inMemory: true)
}
