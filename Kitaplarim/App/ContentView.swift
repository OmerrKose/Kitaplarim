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
    case documents = 4
}

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @AppStorage("selectedTab") var selectedTab: AppTab = .library
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @Query private var allBooks: [Book]
    @State private var deepLinkedBook: Book?
    @State private var documentsRouter = DocumentsRouter()
    @State private var openFileError: String?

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
            Tab("Dosyalar", systemImage: "doc.text", value: AppTab.documents) {
                DocumentsView(router: documentsRouter)
            }
            Tab("Ara", systemImage: "magnifyingglass", value: AppTab.search) {
                NavigationStack {
                    BookSearchView()
                }
            }
        }
        .tint(AppColors.primary)
        // Apple Music style: the tab bar collapses to the selected tab while scrolling down
        // and expands again when scrolling up.
        .tabBarMinimizeBehavior(.onScrollDown)
        .blockingLoading(BlockingLoadingCenter.shared.isActive)
        .sheet(item: $deepLinkedBook) { book in
            NavigationStack {
                BookDetailView(book: book)
            }
            .appColorScheme()
        }
        .onOpenURL { url in
            if url.isFileURL {
                openFile(url)
            } else {
                handleDeepLink(url)
            }
        }
        .alert("Dosya açılamadı", isPresented: openFileErrorBinding) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(openFileError ?? "")
        }
        .onAppear {
            AppLifecycleCoordinator.shared.handleAppAppear(books: allBooks, context: modelContext)
        }
        .onReceive(NotificationCenter.default.publisher(for: WidgetDataSyncService.localNotificationName)) { _ in
            AppLifecycleCoordinator.shared.handleWidgetNotification(books: allBooks, context: modelContext)
        }
        .onChange(of: scenePhase) { _, newPhase in
            AppLifecycleCoordinator.shared.handleScenePhaseChange(to: newPhase, books: allBooks, context: modelContext)
        }
        .onChange(of: allBooks.widgetFingerprint) { _, _ in
            AppLifecycleCoordinator.shared.handleBooksChanged(books: allBooks, context: modelContext)
        }
        .onReceive(NotificationCenter.default.publisher(for: LibrarySyncService.connectivityRestoredNotification)) { _ in
            AppLifecycleCoordinator.shared.handleConnectivityRestored(books: allBooks, context: modelContext)
        }
        .logViewAppearance("ContentView")
    }

    // MARK: - Files from other apps ("Kitaplarım ile aç")
    private func openFile(_ url: URL) {
        selectedTab = .documents
        Task {
            do {
                let document = try await ReaderDocumentStore().openExternalFile(url, context: modelContext)
                documentsRouter.open(document)
            } catch {
                openFileError = error.localizedDescription
            }
        }
    }

    private var openFileErrorBinding: Binding<Bool> {
        Binding(get: { openFileError != nil }, set: { if !$0 { openFileError = nil } })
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
        .modelContainer(for: [Book.self, LibraryList.self, ReaderDocument.self], inMemory: true)
}
