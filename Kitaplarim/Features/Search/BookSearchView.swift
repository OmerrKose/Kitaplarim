//
//  BookSearchView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct BookSearchView: View {
    var isSheet: Bool = false
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: SearchViewModel
    @State private var isSearchActive = false
    
    @State private var showScanner = false
    @State private var showScannedList = false
    @State private var showManualEntry = false
    @State private var showCameraDeniedAlert = false
    @State private var scannerVM = ScannerViewModel()

    @Query private var allBooks: [Book]
    @State private var libraryISBNIndex: [String: Book] = [:]
    @State private var libraryTitleIndex: [String: Book] = [:]
    @State private var toast: ToastMessage? = nil

    init(isSheet: Bool = false, viewModel: SearchViewModel? = nil) {
        self.isSheet = isSheet
        self._viewModel = State(initialValue: viewModel ?? SearchViewModel())
    }

    private var libraryResults: [Book] {
        guard !viewModel.searchText.isEmpty else { return [] }
        return allBooks.filter { $0.matches(query: viewModel.searchText) }
    }

    private var isWaitingForMoreCharacters: Bool {
        let trimmed = viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return viewModel.searchScope == .online && !trimmed.isEmpty && trimmed.count < 3
    }

    private var hasNoResults: Bool {
        let trimmed = viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !viewModel.isLoading else { return false }
        switch viewModel.searchScope {
        case .online:
            if trimmed.count < 3 { return false }
            return viewModel.searchResults.isEmpty && viewModel.errorMessage == nil
        case .library:
            return libraryResults.isEmpty
        }
    }

    /// Arama sonucundaki bir kitabın kütüphanede zaten olup olmadığını O(1) indeks ile döner
    private func existingBook(for item: BookItem) -> Book? {
        if let raw = item.isbn13, let clean = ISBN.clean(raw), let match = libraryISBNIndex[clean] {
            return match
        }
        let normalized = item.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return libraryTitleIndex[normalized]
    }

    private func rebuildIndices() {
        libraryISBNIndex = Dictionary(
            allBooks.compactMap { book -> (String, Book)? in
                guard let raw = book.isbn, let clean = ISBN.clean(raw) else { return nil }
                return (clean, book)
            },
            uniquingKeysWith: { first, _ in first }
        )
        libraryTitleIndex = Dictionary(
            allBooks.map { book in
                (book.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), book)
            },
            uniquingKeysWith: { first, _ in first }
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if let issue = LibrarySyncService.shared.connectionIssue {
                    ConnectionStatusBanner(issue: issue)
                        .padding(.top, 8)
                        .padding(.bottom, 4)
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                }

                // ── Scope switcher ──────
                SearchScopeSelector(selectedScope: $viewModel.searchScope) {
                    dismissKeyboard()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)

                // ── Content ──────
                if viewModel.isLoading && !viewModel.isRetrying && viewModel.searchScope == .online {
                    SearchLoadingView(onDismissKeyboard: dismissKeyboard)
                        .padding(.top, 40)
                } else if let error = viewModel.errorMessage, viewModel.searchScope == .online {
                    SearchErrorView(
                        error: viewModel.searchError,
                        message: error,
                        isRetrying: viewModel.isRetrying,
                        onRetry: { viewModel.retrySearch(isBlocking: false) },
                        onDismissKeyboard: dismissKeyboard
                    )
                    .padding(.top, 40)
                } else if isWaitingForMoreCharacters {
                    SearchWaitingForInputView(onDismissKeyboard: dismissKeyboard)
                        .padding(.top, 40)
                } else if hasNoResults {
                    SearchNoResultsView(
                        query: viewModel.searchText,
                        scope: viewModel.searchScope,
                        onDismissKeyboard: dismissKeyboard
                    )
                    .padding(.top, 40)
                } else {
                    LazyVStack(spacing: 12) {
                        if viewModel.searchText.isEmpty {
                            emptySearchContent
                        } else {
                            searchContent
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                dismissKeyboard()
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .simultaneousGesture(
            DragGesture().onChanged { _ in
                dismissKeyboard()
            }
        )
        .paperBackground()
        .searchable(
            text: $viewModel.searchText,
            isPresented: $isSearchActive,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: viewModel.searchScope == .online ? "Başlık, yazar veya ISBN..." : "Kütüphanende ara..."
        )
        .onChange(of: viewModel.searchText) { _, newText in
            if newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                viewModel.clearResults()
            }
        }
        .onSubmit(of: .search) {
            dismissKeyboard()
            if viewModel.searchScope == .online {
                viewModel.addToRecentSearches(viewModel.searchText)
                viewModel.search(query: viewModel.searchText, force: true, isBlocking: true)
            }
        }
        .task(id: viewModel.searchText) {
            let trimmed = viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, viewModel.searchScope == .online else {
                if trimmed.isEmpty {
                    viewModel.clearResults()
                }
                return
            }
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            viewModel.search(query: trimmed, isBlocking: false)
        }
        .onAppear {
            viewModel.loadRecentSearches()
            rebuildIndices()
            if !viewModel.searchText.isEmpty && viewModel.searchScope == .online && viewModel.searchResults.isEmpty && viewModel.errorMessage == nil {
                viewModel.search(query: viewModel.searchText, isBlocking: false)
            }
        }
        .onChange(of: allBooks.count) { _, _ in
            rebuildIndices()
        }
        .animation(.easeInOut(duration: 0.25), value: LibrarySyncService.shared.connectionIssue)
        .onReceive(NotificationCenter.default.publisher(for: LibrarySyncService.connectivityRestoredNotification)) { _ in
            viewModel.handleConnectivityRestored()
        }
        .toast($toast)
        .navigationTitle("Kitap Ara")
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
        .toolbar {
            if isSheet {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        Text("Kapat")
                            .font(.system(size: 17))
                            .foregroundStyle(AppColors.primary)
                    }
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { requestCameraAndOpenScanner() } label: {
                    Image(systemName: "barcode.viewfinder")
                        .font(.system(size: 17))
                        .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel("Barkod Tara")

                Button { showManualEntry = true } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 17))
                        .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel("Manuel Kitap Ekle")
            }
        }
        .logViewAppearance("BookSearchView")
        .cameraPermissionAlert(isPresented: $showCameraDeniedAlert)
        .barcodeScannerSheet(
            isPresented: $showScanner,
            viewModel: scannerVM,
            onShowScannedList: {
                showScanner = false
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(300))
                    showScannedList = true
                }
            }
        )
        .sheet(isPresented: $showScannedList) {
            ScannedBooksView(viewModel: scannerVM) {
                Task { @MainActor in try? await Task.sleep(for: .milliseconds(300)); showScanner = true }
            }
            .appColorScheme()
        }
        .sheet(isPresented: $showManualEntry) {
            BookFormView()
                .appColorScheme()
        }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    // MARK: - Empty State (before any search)

    @ViewBuilder
    private var emptySearchContent: some View {
        if viewModel.searchScope == .online {
            if !viewModel.recentSearches.isEmpty {
                SearchRecentChipsView(
                    recentSearches: viewModel.recentSearches,
                    onSelect: { recent in
                        viewModel.searchText = recent.displayText
                        viewModel.search(query: recent.query, force: true, isBlocking: true)
                        dismissKeyboard()
                    },
                    onClear: {
                        viewModel.clearRecentSearches()
                    }
                )
            } else {
                SearchPromptEmptyView(
                    systemImage: "magnifyingglass.circle.fill",
                    title: "Kitap Ara",
                    subtitle: "Başlık, yazar veya ISBN ile çevrimiçi kitap ara,\nkütüphanene ekle."
                )
            }
        } else {
            SearchPromptEmptyView(
                systemImage: "books.vertical.circle.fill",
                title: "Kütüphanende Ara",
                subtitle: "Eklediğin kitaplar arasında başlık,\nyazar veya yayınevi ile ara."
            )
        }
    }

    // MARK: - Search Content

    @ViewBuilder
    private var searchContent: some View {
        switch viewModel.searchScope {
        case .online:
            SearchOnlineResultsView(
                results: viewModel.searchResults,
                existingBookProvider: { existingBook(for: $0) },
                onAdd: { item, status in
                    viewModel.addBook(item, status: status, context: modelContext)
                    toast = ToastMessage(message: "Kitap eklendi", type: .success)
                },
                onChangeStatus: { book, status in
                    viewModel.changeStatus(book, to: status)
                },
                onLoadNextPage: {
                    viewModel.loadNextPage()
                },
                onRetryNextPage: {
                    viewModel.retryNextPage()
                },
                isLoadingNextPage: viewModel.isLoadingNextPage,
                nextPageErrorMessage: viewModel.nextPageErrorMessage
            )
        case .library:
            SearchLibraryResultsView(
                results: libraryResults,
                searchText: viewModel.searchText
            )
        }
    }

    private func requestCameraAndOpenScanner() {
        CameraPermissionHelper.requestCameraAccess(
            onAuthorized: { showScanner = true },
            onDenied: { showCameraDeniedAlert = true }
        )
    }
}
