//
//  BookSearchView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import VisionKit
import AVFoundation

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


    /// Arama sonucundaki bir kitabın kütüphanede zaten olup olmadığını döner
    private func existingBook(for item: BookItem) -> Book? {
        // 1. ISBN eşleşmesi (en güvenilir)
        if let isbn = item.isbn13, !isbn.isEmpty,
           let match = libraryISBNIndex[isbn] { return match }
        // 2. Başlık fallback (ISBN yoksa)
        let normalizedTitle = item.title.lowercased().trimmingCharacters(in: .whitespaces)
        return allBooks.first {
            $0.title.lowercased().trimmingCharacters(in: .whitespaces) == normalizedTitle
        }
    }

    private func rebuildISBNIndex() {
        libraryISBNIndex = Dictionary(
            allBooks.compactMap { book -> (String, Book)? in
                guard let isbn = book.isbn, !isbn.isEmpty else { return nil }
                return (isbn, book)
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
                }

                // ── Scope switcher (scrolls seamlessly with content) ──────
                scopeSwitcher
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                // ── Content ──────────────────────────────────────────────
                if viewModel.isLoading && viewModel.searchScope == .online {
                    loadingView
                        .padding(.top, 40)
                } else if let error = viewModel.errorMessage, viewModel.searchScope == .online {
                    errorView(error)
                        .padding(.top, 40)
                } else if isWaitingForMoreCharacters {
                    waitingForInputView
                        .padding(.top, 40)
                } else if hasNoResults {
                    noResultsView(scope: viewModel.searchScope)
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
        .background(AppColors.background.ignoresSafeArea())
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
            rebuildISBNIndex()
            if !viewModel.searchText.isEmpty && viewModel.searchScope == .online && viewModel.searchResults.isEmpty && viewModel.errorMessage == nil {
                viewModel.search(query: viewModel.searchText, isBlocking: false)
            }
        }
        .onChange(of: allBooks.count) { _, _ in
            rebuildISBNIndex()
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
                Button { showManualEntry = true } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 17))
                        .foregroundStyle(AppColors.primary)
                }
            }
        }
        .logViewAppearance("BookSearchView")
        .cameraPermissionAlert(isPresented: $showCameraDeniedAlert)
        .sheet(isPresented: $showScanner) { scannerSheet }
        .sheet(isPresented: $showScannedList) {
            ScannedBooksView(viewModel: scannerVM) {
                Task { @MainActor in try? await Task.sleep(for: .milliseconds(300)); showScanner = true }
            }
        }
        .sheet(isPresented: $showManualEntry) { BookFormView() }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    // MARK: - Scope Switcher (Apple Music style)

    private var scopeSwitcher: some View {
        HStack(spacing: 0) {
            ForEach(SearchScope.allCases) { scope in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        viewModel.searchScope = scope
                    }
                    dismissKeyboard()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: scope == .online ? "globe" : "books.vertical")
                            .font(AppTypography.captionBold)
                        Text(scope.rawValue)
                            .font(AppTypography.subheadlineBold)
                    }
                    .foregroundStyle(viewModel.searchScope == scope ? .white : AppColors.primaryText)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background {
                        if viewModel.searchScope == scope {
                            Capsule()
                                .fill(AppColors.accent)
                                .matchedGeometryEffect(id: "scopeBackground", in: scopeNamespace)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
    }

    @Namespace private var scopeNamespace

    // MARK: - Empty State (before any search)

    @ViewBuilder
    private var emptySearchContent: some View {
        if viewModel.searchScope == .online {
            onlineEmptyState
        } else {
            libraryEmptyState
        }
    }

    private var onlineEmptyState: some View {
        VStack(spacing: 0) {
            // Son aramalar
            if !viewModel.recentSearches.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Son Aramalar")
                            .font(.system(size: 17, weight: .bold))
                        Spacer()
                        Button("Temizle") { viewModel.clearRecentSearches() }
                            .font(.system(size: 14))
                            .foregroundStyle(Color.accentColor)
                    }
                    .padding(.horizontal, 16)

                    // Chip grid
                    FlowLayout(spacing: 8) {
                        ForEach(viewModel.recentSearches) { recent in
                            Button {
                                viewModel.searchText = recent.displayText
                                viewModel.search(query: recent.query, force: true, isBlocking: true)
                                dismissKeyboard()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "clock")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.secondary)
                                    Text(recent.displayText)
                                        .font(.system(size: 14))
                                        .foregroundStyle(.primary)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Color(uiColor: .secondarySystemFill))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.top, 20)
            } else {
                // Hiç arama yoksa büyük prompt
                VStack(spacing: 16) {
                    Image(systemName: "magnifyingglass.circle.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(.quaternary)
                        .padding(.top, 60)

                    Text("Kitap Ara")
                        .font(.system(size: 22, weight: .bold))

                    Text("Başlık, yazar veya ISBN ile çevrimiçi kitap ara,\nkütüphanene ekle.")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
            }
        }
    }

    private var libraryEmptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "books.vertical.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(.quaternary)
                .padding(.top, 60)

            Text("Kütüphanende Ara")
                .font(.system(size: 22, weight: .bold))

            Text("Eklediğin kitaplar arasında başlık,\nyazar veya yayınevi ile ara.")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    // MARK: - Search Content

    @ViewBuilder
    private var searchContent: some View {
        switch viewModel.searchScope {
        case .online:
            onlineResultsContent
        case .library:
            libraryResultsContent
        }
    }

    // MARK: - Online Results

    @ViewBuilder
    private var onlineResultsContent: some View {
        if !viewModel.searchResults.isEmpty {
            resultHeader(count: viewModel.searchResults.count, label: "Çevrimiçi Sonuç")

            VStack(spacing: 0) {
                ForEach(Array(viewModel.searchResults.enumerated()), id: \.element.id) { index, item in
                    let matched = existingBook(for: item)
                    NavigationLink(destination: BookPreviewDetail(item: item, onAdd: { status in
                        viewModel.addBook(item, status: status, context: modelContext)
                        toast = ToastMessage(message: "Kitap eklendi", type: .success)
                    })) {
                        BookSearchRow(
                            item: item,
                            existingBook: matched,
                            onAdd: { status in 
                                viewModel.addBook(item, status: status, context: modelContext)
                                toast = ToastMessage(message: "Kitap eklendi", type: .success)
                            },
                            onChangeStatus: { book, status in viewModel.changeStatus(book, to: status) }
                        )
                    }
                    .buttonStyle(.plain)
                    .animation(.spring(response: 0.3), value: matched?.status)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
    
                    if index < viewModel.searchResults.count - 1 {
                        Divider()
                            .padding(.leading, 82)
                    }
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
            )
            .padding(.horizontal, 16)
            .animation(AppAnimation.spring, value: viewModel.searchResults.count)
        }
    }

    // MARK: - Library Results

    @ViewBuilder
    private var libraryResultsContent: some View {
        if !libraryResults.isEmpty {
            resultHeader(count: libraryResults.count, label: "Kütüphanende")

            VStack(spacing: 0) {
                ForEach(Array(libraryResults.enumerated()), id: \.element.id) { index, book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        LibraryBookRow(book: book, searchText: viewModel.searchText)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)

                    if index < libraryResults.count - 1 {
                        Divider()
                            .padding(.leading, 82)
                    }
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
            .appSubtleBorder(radius: AppRadius.large)
            .padding(.horizontal, 16)
        }
    }

    // MARK: - State Views

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
                .scaleEffect(1.4)
                .tint(AppColors.accent)

            Text("Kitaplar Aranıyor...")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            dismissKeyboard()
        }
    }

    private func errorView(_ message: String) -> some View {
        let isOffline: Bool = {
            if case .networkUnavailable = viewModel.searchError {
                return true
            }
            return false
        }()
        let title = isOffline ? "İnternet Bağlantısı Yok" : "Sunucuya Bağlanılamıyor"
        let iconName = isOffline ? "wifi.slash" : "exclamationmark.icloud.fill"

        return VStack(spacing: 16) {
            Image(systemName: iconName)
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(isOffline ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.orange))

            VStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
            }

            Button {
                viewModel.retrySearch(isBlocking: true)
            } label: {
                Label("Tekrar Dene", systemImage: "arrow.clockwise")
                    .font(.system(size: 15, weight: .medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.accent)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            dismissKeyboard()
        }
    }

    private var waitingForInputView: some View {
        VStack(spacing: 14) {
            Image(systemName: "text.cursor")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.tertiary)

            VStack(spacing: 6) {
                Text("Arama Yapılıyor...")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)

                Text("Aramanın başlaması için en az 3 karakter girmelisiniz.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            dismissKeyboard()
        }
    }

    private func noResultsView(scope: SearchScope) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.tertiary)

            VStack(spacing: 6) {
                Text("Sonuç Bulunamadı")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(scope == .online
                     ? "“\(viewModel.searchText)” için çevrimiçi sonuç bulunamadı."
                     : "“\(viewModel.searchText)” kütüphanenizde bulunamadı.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            dismissKeyboard()
        }
    }

    private func resultHeader(count: Int, label: String) -> some View {
        HStack {
            Text("\(count) \(label)")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Scanner Sheet

    @ViewBuilder
    private var scannerSheet: some View {
        if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
            ScannerSheetView(
                viewModel: scannerVM,
                isScanning: $showScanner,
                onShowScannedList: {
                    showScanner = false
                    Task { @MainActor in try? await Task.sleep(for: .milliseconds(300)); showScannedList = true }
                },
                onDismiss: { showScanner = false }
            )
        } else {
            Text("Kamera erişimi mevcut değil veya desteklenmiyor.")
        }
    }

    private func requestCameraAndOpenScanner() {
        CameraPermissionHelper.requestCameraAccess(
            onAuthorized: { showScanner = true },
            onDenied: { showCameraDeniedAlert = true }
        )
    }
}

