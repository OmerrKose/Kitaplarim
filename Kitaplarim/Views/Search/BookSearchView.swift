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
    @State private var toast: ToastMessage? = nil

    init(isSheet: Bool = false, viewModel: SearchViewModel? = nil) {
        self.isSheet = isSheet
        self._viewModel = State(initialValue: viewModel ?? SearchViewModel())
    }

    private var libraryResults: [Book] {
        guard !viewModel.searchText.isEmpty else { return [] }
        return allBooks.filter { $0.matches(query: viewModel.searchText) }
    }

    private var hasNoResults: Bool {
        guard !viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !viewModel.isLoading else { return false }
        switch viewModel.searchScope {
        case .online:
            return viewModel.searchResults.isEmpty && viewModel.errorMessage == nil
        case .library:
            return libraryResults.isEmpty
        }
    }

    /// ISBN'e göre O(1) lookup tablosu — allBooks zaten bellekte
    private var libraryISBNIndex: [String: Book] {
        Dictionary(
            allBooks.compactMap { book -> (String, Book)? in
                guard let isbn = book.isbn, !isbn.isEmpty else { return nil }
                return (isbn, book)
            },
            uniquingKeysWith: { first, _ in first }
        )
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

    var body: some View {
        VStack(spacing: 0) {
            // ── Scope switcher (Apple Music pill style) ────────────────
            scopeSwitcher
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)

            // ── Content ────────────────────────────────────────────────
            if viewModel.isLoading && viewModel.searchScope == .online {
                loadingView
            } else if let error = viewModel.errorMessage, viewModel.searchScope == .online {
                errorView(error)
            } else if hasNoResults {
                noResultsView(scope: viewModel.searchScope)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        if viewModel.searchText.isEmpty {
                            emptySearchContent
                        } else {
                            searchContent
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        dismissKeyboard()
                    }
                    .padding(.vertical, 8)
                }
                .scrollDismissesKeyboard(.immediately)
                .simultaneousGesture(
                    DragGesture().onChanged { _ in
                        dismissKeyboard()
                    }
                )
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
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
                viewModel.search(query: viewModel.searchText, force: true)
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
            viewModel.search(query: trimmed)
        }
        .onAppear {
            if !viewModel.searchText.isEmpty && viewModel.searchScope == .online && viewModel.searchResults.isEmpty && viewModel.errorMessage == nil {
                viewModel.search(query: viewModel.searchText)
            }
        }
        .toast($toast)
        .navigationTitle("Kitap Ara")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isSheet {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        Text("Kapat")
                            .fontWeight(.medium)
                    }
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { requestCameraAndOpenScanner() } label: {
                    Image(systemName: "barcode.viewfinder")
                }
                Button { showManualEntry = true } label: {
                    Image(systemName: "square.and.pencil")
                }
            }
        }
        .logViewAppearance("BookSearchView")
        .cameraPermissionAlert(isPresented: $showCameraDeniedAlert)
        .sheet(isPresented: $showScanner) { scannerSheet }
        .sheet(isPresented: $showScannedList) {
            ScannedBooksView(viewModel: scannerVM) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showScanner = true }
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
                            .font(.system(size: 14, weight: .semibold))
                        Text(scope.rawValue)
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(viewModel.searchScope == scope ? .white : AppColors.primaryText)
                    .padding(.vertical, 10)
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
                                viewModel.search(query: recent.query, force: true)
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
                        libraryBookRow(book)
                    }
                    .buttonStyle(.plain)

                    if index < libraryResults.count - 1 {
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
        }
    }

    private func libraryBookRow(_ book: Book) -> some View {
        HStack(alignment: .center, spacing: 14) {

            // Cover
            BookCoverView(book: book, width: 54, height: 78, cornerRadius: 8)

            VStack(alignment: .leading, spacing: 5) {
                Text(book.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                if !book.authors.isEmpty {
                    Text(book.authors.joined(separator: ", "))
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                // Distinguishing metadata line: Genre, Page count & Year
                HStack(spacing: 6) {
                    if let genre = book.genre ?? book.categories?.first, !genre.isEmpty {
                        Text(genre)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(AppColors.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppColors.accent.opacity(0.12))
                            .clipShape(Capsule())
                    }

                    if let pages = book.pageCount, pages > 0 {
                        Text("\(pages) sf")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }

                    if let publisher = book.publisher, !publisher.isEmpty {
                        Text("• \(publisher)")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                    }
                }

                HStack(spacing: 8) {
                    ReadingStatusBadge(status: book.status, isCompact: true)

                    if let rating = book.rating, rating > 0 {
                        StarRatingDisplayView(rating: rating)
                    }
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.quaternary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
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
        VStack(spacing: 16) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.tertiary)

            VStack(spacing: 6) {
                Text("Kitap Kaynağına Ulaşılamadı")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
            }

            Button {
                viewModel.retrySearch()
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
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showScannedList = true }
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

