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

    @State private var viewModel = SearchViewModel.shared
    @State private var isSearchActive = false
    
    @State private var showScanner = false
    @State private var showScannedList = false
    @State private var showManualEntry = false
    @State private var showCameraDeniedAlert = false
    @State private var scannerVM = ScannerViewModel()

    @Query private var allBooks: [Book]
    @State private var toast: ToastMessage? = nil

    private var libraryResults: [Book] {
        guard !viewModel.searchText.isEmpty else { return [] }
        return allBooks.filter { $0.matches(query: viewModel.searchText) }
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
                .padding(.bottom, 10)

            Divider().opacity(0.4)

            // ── Content ────────────────────────────────────────────────
            ScrollView {
                LazyVStack(spacing: 0) {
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
            }
            .scrollDismissesKeyboard(.immediately)
            .simultaneousGesture(
                DragGesture().onChanged { _ in
                    dismissKeyboard()
                }
            )
            .background(
                Color(.systemGroupedBackground)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        dismissKeyboard()
                    }
            )
        }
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
                    Text(scope.rawValue)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(viewModel.searchScope == scope ? .white : .primary)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background {
                            if viewModel.searchScope == scope {
                                Capsule()
                                    .fill(Color.accentColor)
                                    .matchedGeometryEffect(id: "scopeBackground", in: scopeNamespace)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Color(uiColor: .secondarySystemFill), in: Capsule())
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
        if viewModel.isLoading {
            loadingView
        } else if let msg = viewModel.errorMessage {
            errorView(msg)
        } else if viewModel.searchResults.isEmpty {
            noResultsView(scope: .online)
        } else {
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
            .animation(AppAnimation.spring, value: viewModel.searchResults.count)
        }
    }

    // MARK: - Library Results

    @ViewBuilder
    private var libraryResultsContent: some View {
        if libraryResults.isEmpty {
            noResultsView(scope: .library)
        } else {
            resultHeader(count: libraryResults.count, label: "Kütüphanende")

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
    }

    private func libraryBookRow(_ book: Book) -> some View {
        HStack(alignment: .center, spacing: 14) {

            // Cover
            BookCoverView(book: book, width: 52, height: 76, cornerRadius: 8)

            VStack(alignment: .leading, spacing: 4) {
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

                if let publisher = book.publisher, !publisher.isEmpty {
                    Text(publisher)
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                HStack(spacing: 8) {
                    ReadingStatusBadge(status: book.status)

                    if let rating = book.rating, rating > 0 {
                        HStack(spacing: 2) {
                            ForEach(1...5, id: \.self) { star in
                                Image(systemName: star <= rating ? "star.fill" : "star")
                                    .font(.system(size: 10))
                                    .foregroundStyle(star <= rating ? Color.orange : Color(.systemGray4))
                            }
                        }
                    }
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.quaternary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - State Views

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
                .scaleEffect(1.3)
                .tint(Color.accentColor)
                .padding(.top, 60)
            Text("Kitaplar aranıyor...")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
        }
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 40))
                .foregroundStyle(.orange)
                .padding(.top, 50)

            Text(message)
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button {
                viewModel.retrySearch()
            } label: {
                Label("Tekrar Dene", systemImage: "arrow.clockwise")
                    .font(.system(size: 14, weight: .medium))
            }
            .buttonStyle(.bordered)
        }
    }

    private func noResultsView(scope: SearchScope) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(.quaternary)
                .padding(.top, 50)

            Text("Sonuç Bulunamadı")
                .font(.system(size: 17, weight: .semibold))

            Text(scope == .online
                 ? "\"\(viewModel.searchText)\" için çevrimiçi sonuç bulunamadı."
                 : "\"\(viewModel.searchText)\" kütüphanenizde bulunamadı.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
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

// MARK: - FlowLayout (chip grid için)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let height = rows.map { $0.map { $0.size.height }.max() ?? 0 }.reduce(0, +)
            + CGFloat(max(0, rows.count - 1)) * spacing
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            let rowHeight = row.map { $0.size.height }.max() ?? 0
            var x = bounds.minX
            for item in row {
                item.view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(item.size))
                x += item.size.width + spacing
            }
            y += rowHeight + spacing
        }
    }

    private struct RowItem {
        let view: LayoutSubview
        let size: CGSize
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [[RowItem]] {
        let maxWidth = proposal.width ?? .infinity
        var rows: [[RowItem]] = [[]]
        var currentX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && !rows.last!.isEmpty {
                rows.append([])
                currentX = 0
            }
            rows[rows.count - 1].append(RowItem(view: subview, size: size))
            currentX += size.width + spacing
        }
        return rows
    }
}
