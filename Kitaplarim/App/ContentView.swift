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
    case reading = 2
    case search = 3
}

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @AppStorage("selectedTab") var selectedTab: AppTab = .library
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @Query private var allBooks: [Book]
    @State private var deepLinkedBook: Book?

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Kitaplık", systemImage: "books.vertical.fill", value: AppTab.library) {
                LibraryView()
            }
            Tab("Listeler", systemImage: "list.bullet.rectangle", value: AppTab.lists) {
                ListsView()
            }
            Tab("Okuma", systemImage: "chart.bar.fill", value: AppTab.reading) {
                NavigationStack {
                    ReadingGoalsDashboardView()
                }
            }
            Tab("Ara", systemImage: "magnifyingglass", value: AppTab.search) {
                NavigationStack {
                    BookSearchView()
                }
            }
        }
        .tint(AppColors.primary)
        .blockingLoading(BlockingLoadingCenter.shared.isActive)
        .sheet(item: $deepLinkedBook) { book in
            NavigationStack {
                BookDetailView(book: book)
            }
            .appColorScheme()
        }
        .onOpenURL { url in
            handleDeepLink(url)
        }
        .onAppear {
            registerDarwinWidgetObserver()
            WidgetDataSyncService.shared.reconcileFromWidget(books: allBooks, context: modelContext)
            WidgetDataSyncService.shared.sync(books: allBooks)
            BookGenreMigrationService.shared.migrateIfNeeded(books: allBooks, context: modelContext)
            BookTitleRefreshService.shared.refreshIfNeeded(books: allBooks, context: modelContext)
            Task {
                let issue = await LibrarySyncService.shared.checkConnectivityAndServer()
                if issue == nil {
                    await LibrarySyncService.shared.sync(books: allBooks, context: modelContext)
                }
            }
            Task { await CloudBackupService.shared.performAutoBackupIfNeeded() }
            NotificationScheduler.shared.configureDelegate()
        }
        .onReceive(NotificationCenter.default.publisher(for: WidgetDataSyncService.localNotificationName)) { _ in
            WidgetDataSyncService.shared.reconcileFromWidget(books: allBooks, context: modelContext)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                LibrarySyncService.shared.handleSceneActive()
                WidgetDataSyncService.shared.reconcileFromWidget(books: allBooks, context: modelContext)
                WidgetDataSyncService.shared.sync(books: allBooks)
                Task {
                    let issue = await LibrarySyncService.shared.checkConnectivityAndServer()
                    if issue == nil {
                        await LibrarySyncService.shared.sync(books: allBooks, context: modelContext)
                    }
                }
                Task {
                    await NotificationScheduler.shared.refreshDailyReminderScheduleIfNeeded()
                }
            } else if newPhase == .background {
                LibrarySyncService.shared.handleSceneBackground()
                WidgetDataSyncService.shared.reconcileFromWidget(books: allBooks, context: modelContext)
                WidgetDataSyncService.shared.syncImmediately(books: allBooks)
            }
        }
        .onChange(of: allBooks.widgetFingerprint) { _, _ in
            WidgetDataSyncService.shared.sync(books: allBooks)
            Task {
                await LibrarySyncService.shared.sync(books: allBooks, context: modelContext)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: LibrarySyncService.connectivityRestoredNotification)) { _ in
            Task {
                await LibrarySyncService.shared.sync(books: allBooks, context: modelContext)
            }
        }
        .logViewAppearance("ContentView")
    }

    private func registerDarwinWidgetObserver() {
        struct DarwinRegistration {
            nonisolated(unsafe) static var isRegistered = false
        }
        guard !DarwinRegistration.isRegistered else { return }
        DarwinRegistration.isRegistered = true

        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let callback: CFNotificationCallback = { _, _, _, _, _ in
            Task { @MainActor in
                NotificationCenter.default.post(name: WidgetDataSyncService.localNotificationName, object: nil)
            }
        }
        CFNotificationCenterAddObserver(
            center,
            nil,
            callback,
            WidgetDataSyncService.darwinNotificationName as CFString,
            nil,
            .deliverImmediately
        )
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
            selectedTab = .reading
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
