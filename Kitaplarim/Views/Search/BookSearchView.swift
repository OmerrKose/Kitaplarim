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

// Arama kapsamı
enum SearchScope: String, CaseIterable, Identifiable {
    case online  = "Çevrimiçi"
    case library = "Kütüphanem"
    var id: String { rawValue }
}

struct BookSearchView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var isSearchActive = false
    @State private var activeQuery = ""
    @State private var searchResults: [BookItem] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    @State private var showScanner = false
    @State private var showScannedList = false
    @State private var showManualEntry = false
    @State private var showCameraDeniedAlert = false
    @State private var scannerVM = ScannerViewModel()

    @State private var searchScope: SearchScope = .online

    @AppStorage("recentSearches") private var recentSearchesData: Data = Data()
    @State private var recentSearches: [RecentSearch] = []

    @Query private var allBooks: [Book]

    private let openLibraryAPI = OpenLibraryAPI()
    private let googleBooksAPI = GoogleBooksAPI()

    private var libraryResults: [Book] {
        guard !searchText.isEmpty else { return [] }
        return allBooks.filter { $0.matches(query: searchText) }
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
                    if searchText.isEmpty {
                        emptySearchContent
                    } else {
                        searchContent
                    }
                }
            }
        }
        .searchable(
            text: $searchText,
            isPresented: $isSearchActive,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: searchScope == .online ? "Başlık, yazar veya ISBN..." : "Kütüphanende ara..."
        )
        .onSubmit(of: .search) {
            if searchScope == .online {
                addToRecentSearches(RecentSearch(displayText: searchText, query: searchText))
                guard searchText != activeQuery else { return }
                activeQuery = searchText
                performSearch(query: searchText)
            }
        }
        .onChange(of: searchText) { _, newValue in
            if newValue.isEmpty {
                searchResults = []
                errorMessage = nil
                activeQuery = ""
            } else if searchScope == .online && newValue.count >= 3 {
                activeQuery = ""
                Task {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    if searchText == newValue && activeQuery.isEmpty {
                        activeQuery = newValue
                        performSearch(query: newValue)
                    }
                }
            }
        }
        .onChange(of: searchScope) { _, _ in
            // Scope değişince online araması yeniden tetiklensin
            if !searchText.isEmpty && searchScope == .online {
                activeQuery = ""
                searchResults = []
                errorMessage = nil
                Task {
                    try? await Task.sleep(nanoseconds: 200_000_000)
                    if !searchText.isEmpty {
                        activeQuery = searchText
                        performSearch(query: searchText)
                    }
                }
            }
        }
        .onAppear { loadRecentSearches() }
        .navigationTitle("Kitap Ara")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { requestCameraAndOpenScanner() } label: {
                    Image(systemName: "barcode.viewfinder")
                }
                Button { showManualEntry = true } label: {
                    Image(systemName: "square.and.pencil")
                }
            }
        }
        .alert("Kamera Erişimi Gerekli", isPresented: $showCameraDeniedAlert) {
            Button("Ayarları Aç") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("İptal", role: .cancel) { }
        } message: {
            Text("Barkod taramak için kamera erişimi gerekli.")
        }
        .sheet(isPresented: $showScanner) { scannerSheet }
        .sheet(isPresented: $showScannedList) {
            ScannedBooksView(viewModel: scannerVM) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showScanner = true }
            }
        }
        .sheet(isPresented: $showManualEntry) { BookFormView() }
    }

    // MARK: - Scope Switcher (Apple Music style)

    private var scopeSwitcher: some View {
        HStack(spacing: 0) {
            ForEach(SearchScope.allCases) { scope in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        searchScope = scope
                    }
                } label: {
                    Text(scope.rawValue)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(searchScope == scope ? .white : .primary)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background {
                            if searchScope == scope {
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
        if searchScope == .online {
            onlineEmptyState
        } else {
            libraryEmptyState
        }
    }

    private var onlineEmptyState: some View {
        VStack(spacing: 0) {
            // Son aramalar
            if !recentSearches.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Son Aramalar")
                            .font(.system(size: 17, weight: .bold))
                        Spacer()
                        Button("Temizle") { clearRecentSearches() }
                            .font(.system(size: 14))
                            .foregroundStyle(Color.accentColor)
                    }
                    .padding(.horizontal, 16)

                    // Chip grid
                    FlowLayout(spacing: 8) {
                        ForEach(recentSearches) { recent in
                            Button {
                                searchText = recent.displayText
                                activeQuery = recent.query
                                performSearch(query: recent.query)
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
        switch searchScope {
        case .online:
            onlineResultsContent
        case .library:
            libraryResultsContent
        }
    }

    // MARK: - Online Results

    @ViewBuilder
    private var onlineResultsContent: some View {
        if isLoading {
            loadingView
        } else if let msg = errorMessage {
            errorView(msg)
        } else if searchResults.isEmpty {
            noResultsView(scope: .online)
        } else {
            resultHeader(count: searchResults.count, label: "Çevrimiçi Sonuç")

            ForEach(Array(searchResults.enumerated()), id: \.element.id) { index, item in
                let matched = existingBook(for: item)
                NavigationLink(destination: BookPreviewDetail(item: item, onAdd: { status in
                    addBook(item, status: status)
                })) {
                    BookSearchRow(
                        item: item,
                        existingBook: matched,
                        onAdd: { status in addBook(item, status: status) },
                        onChangeStatus: { book, status in changeStatus(book, to: status) }
                    )
                }
                .buttonStyle(.plain)
                .animation(.spring(response: 0.3), value: matched?.status)

                if index < searchResults.count - 1 {
                    Divider()
                        .padding(.leading, 82)
                }
            }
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
            Group {
                if let data = book.coverImageData, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().aspectRatio(contentMode: .fill)
                } else if let url = book.thumbnailURL {
                    AsyncImage(url: url) { phase in
                        if case .success(let img) = phase {
                            img.resizable().aspectRatio(contentMode: .fill)
                        } else {
                            libraryPlaceholder
                        }
                    }
                } else {
                    libraryPlaceholder
                }
            }
            .frame(width: 52, height: 76)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 4, x: 0, y: 2)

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

                HStack(spacing: 4) {
                    Image(systemName: book.status.icon)
                        .font(.system(size: 9, weight: .bold))
                    Text(LocalizedStringKey(book.status.rawValue))
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(book.status.color)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(book.status.color.opacity(0.12))
                .clipShape(Capsule())
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var libraryPlaceholder: some View {
        Rectangle()
            .foregroundStyle(Color(uiColor: .tertiarySystemFill))
            .overlay {
                Image(systemName: "book.closed")
                    .foregroundStyle(Color(uiColor: .secondaryLabel))
                    .font(.system(size: 18))
            }
    }

    // MARK: - Shared Sub-views

    private var loadingView: some View {
        VStack(spacing: 14) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Kitaplar aranıyor...")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    private func errorView(_ msg: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
                .padding(.top, 40)

            Text("Arama Yapılamadı")
                .font(.system(size: 18, weight: .bold))

            Text(msg)
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            HStack(spacing: 12) {
                Button("Tekrar Dene") {
                    errorMessage = nil
                    activeQuery = ""
                    performSearch(query: searchText)
                }
                .buttonStyle(.borderedProminent)

                Button("Manuel Ekle") { showManualEntry = true }
                    .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func noResultsView(scope: SearchScope) -> some View {
        VStack(spacing: 16) {
            Image(systemName: scope == .online ? "book.closed.fill" : "books.vertical.fill")
                .font(.system(size: 48))
                .foregroundStyle(.quaternary)
                .padding(.top, 40)

            Text("Sonuç Bulunamadı")
                .font(.system(size: 18, weight: .bold))

            Text(scope == .online
                 ? "\"\(searchText)\" için çevrimiçi kitap bulunamadı."
                 : "Kütüphanende \"\(searchText)\" ile eşleşen kitap yok.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            if scope == .online {
                Button("Manuel Ekle") { showManualEntry = true }
                    .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func resultHeader(count: Int, label: String) -> some View {
        HStack {
            Text("\(count) \(label)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 4)
    }

    // MARK: - Camera

    private func requestCameraAndOpenScanner() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:      showScanner = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { if granted { self.showScanner = true } }
            }
        case .denied, .restricted: showCameraDeniedAlert = true
        @unknown default:      showScanner = true
        }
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

    // MARK: - Search

    private func performSearch(query: String) {
        guard !query.isEmpty else { return }

        isLoading = true
        errorMessage = nil
        searchResults = []

        Task {
            do {
                var googleResults = [BookItem]()
                do {
                    googleResults = try await googleBooksAPI.searchBooks(query: query)
                } catch {
                    googleResults = []
                }

                if !googleResults.isEmpty {
                    await MainActor.run { searchResults = googleResults }
                } else {
                    let openResults = try await openLibraryAPI.searchBooks(query: query)
                    await MainActor.run { searchResults = openResults }
                }
            } catch let urlError as URLError {
                let msg: String
                switch urlError.code {
                case .notConnectedToInternet: msg = "İnternet bağlantısı yok."
                case .timedOut:               msg = "Bağlantı zaman aşımına uğradı."
                case .cannotFindHost,
                     .cannotConnectToHost:    msg = "Sunucuya bağlanılamadı."
                default:                      msg = "Ağ hatası oluştu."
                }
                await MainActor.run { errorMessage = msg }
            } catch let apiError as APIError {
                await MainActor.run { errorMessage = apiError.localizedDescription }
            } catch {
                await MainActor.run {
                    errorMessage = "Sonuç alınamadı. İnternet bağlantınızı kontrol edin."
                }
            }
            await MainActor.run { isLoading = false }
        }
    }

    private func addBook(_ item: BookItem, status: ReadingStatus) {
        let newBook = Book(
            title: item.title,
            authors: item.authors,
            isbn: item.isbn13,
            pageCount: item.pageCount,
            publisher: item.publisher,
            publishedDate: item.publishedDate,
            descriptionText: item.description,
            thumbnailURL: item.thumbnailURL,
            genre: item.genre,
            status: status
        )
        modelContext.insert(newBook)
    }

    private func changeStatus(_ book: Book, to status: ReadingStatus) {
        withAnimation(.spring(response: 0.3)) {
            book.status = status
        }
    }

    // MARK: - Recent Searches

    private func loadRecentSearches() {
        if let decoded = try? JSONDecoder().decode([RecentSearch].self, from: recentSearchesData) {
            recentSearches = decoded
        }
    }

    private func saveRecentSearches() {
        if let encoded = try? JSONEncoder().encode(recentSearches) {
            recentSearchesData = encoded
        }
    }

    private func addToRecentSearches(_ recent: RecentSearch) {
        recentSearches.removeAll { $0.query == recent.query }
        recentSearches.insert(recent, at: 0)
        if recentSearches.count > 10 { recentSearches.removeLast() }
        saveRecentSearches()
    }

    private func deleteRecentSearch(at offsets: IndexSet) {
        recentSearches.remove(atOffsets: offsets)
        saveRecentSearches()
    }

    private func clearRecentSearches() {
        recentSearches.removeAll()
        saveRecentSearches()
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
