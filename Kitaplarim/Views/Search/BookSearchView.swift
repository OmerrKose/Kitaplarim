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
    @State private var activeQuery = ""
    @State private var searchResults: [BookItem] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    @State private var showScanner = false
    @State private var showScannedList = false
    @State private var showManualEntry = false
    @State private var showCameraDeniedAlert = false
    @State private var scannerVM = ScannerViewModel()

    // Kapsam seçici — safeAreaInset ile üstte sabit durur
    @State private var searchScope: SearchScope = .online

    // Recent Searches Persistence
    @AppStorage("recentSearches") private var recentSearchesData: Data = Data()
    @State private var recentSearches: [RecentSearch] = []

    // Kütüphane araması için
    @Query private var allBooks: [Book]

    private let openLibraryAPI = OpenLibraryAPI()
    private let googleBooksAPI = GoogleBooksAPI()

    // Kütüphanede filtrelenmiş sonuçlar
    private var libraryResults: [Book] {
        guard !searchText.isEmpty else { return [] }
        let q = searchText.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return allBooks.filter { book in
            book.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) ||
            book.authors.contains {
                $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
            } ||
            (book.publisher ?? "").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
        }
    }

    var body: some View {
        // Scope picker: safeAreaInset ile List'in üstüne, search bar'ın hemen altına yerleşiyor
        List {
            // ─── Son Aramalar — scope'tan bağımsız, online'da görünür ───────
            if searchScope == .online && !recentSearches.isEmpty {
                Section {
                    ForEach(recentSearches) { recent in
                        Button {
                            searchText = recent.displayText
                            activeQuery = recent.query
                            performSearch(query: recent.query)
                        } label: {
                            HStack {
                                Image(systemName: "clock.arrow.circlepath")
                                    .foregroundStyle(.secondary)
                                    .frame(width: 18)
                                Text(recent.displayText)
                                    .foregroundStyle(.primary)
                            }
                        }
                    }
                    .onDelete(perform: deleteRecentSearch)
                } header: {
                    HStack {
                        Text("Son Aramalar")
                        Spacer()
                        Button("Temizle") { clearRecentSearches() }
                            .font(.caption)
                    }
                }
            }

            // ─── İçerik alanı ──────────────────────────────────────────────
            if !searchText.isEmpty {
                switch searchScope {
                case .online:
                    onlineResultsSection
                case .library:
                    libraryResultsSection
                }
            } else {
                if searchScope == .library {
                    ContentUnavailableView {
                        Label("Kütüphanede Ara", systemImage: "books.vertical")
                    } description: {
                        Text("Kütüphanendeki kitaplar arasında arama yap.")
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                } else if recentSearches.isEmpty {
                    ContentUnavailableView {
                        Label("Kitap Ara", systemImage: "magnifyingglass")
                    } description: {
                        Text("Başlık, yazar veya ISBN ile kitap ara ve kütüphanene ekle.")
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
            }
        }
        // ─── Scope picker: List'in üstünde, search bar'ın hemen altında ────
        .safeAreaInset(edge: .top, spacing: 0) {
            Picker("Kapsam", selection: $searchScope) {
                ForEach(SearchScope.allCases) { scope in
                    Text(scope.rawValue).tag(scope)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.bar)  // navigation bar'la aynı malzeme
        }
        .searchable(
            text: $searchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: searchScope == .online ? "Çevrimiçi kitap ara..." : "Kütüphanende ara..."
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
            } else if searchScope == .online && newValue.count > 3 && activeQuery.isEmpty {
                Task {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    if searchText == newValue {
                        activeQuery = newValue
                        performSearch(query: newValue)
                    }
                }
            }
        }
        .onChange(of: searchScope) { _, _ in
            searchResults = []
            errorMessage = nil
            activeQuery = ""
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
            Text("Barkod taramak için kamera erişimi gerekli. Ayarlar > Kitaplarim > Kamera'dan etkinleştirin.")
        }
        .sheet(isPresented: $showScanner) { scannerSheet }
        .sheet(isPresented: $showScannedList) {
            ScannedBooksView(viewModel: scannerVM) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showScanner = true }
            }
        }
        .sheet(isPresented: $showManualEntry) { AddBookManualView() }
    }

    // MARK: - Online Results Section

    @ViewBuilder
    private var onlineResultsSection: some View {
        if isLoading {
            Section {
                ProgressView()
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .listRowSeparator(.hidden)
        } else if let msg = errorMessage {
            Section {
                VStack(spacing: 12) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.largeTitle)
                        .foregroundStyle(.orange)
                    Text("Arama Yapılamadı")
                        .font(.headline)
                    Text(msg)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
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
                .padding(.vertical, 16)
            }
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
        } else if searchResults.isEmpty {
            Section {
                ContentUnavailableView {
                    Label("Sonuç Yok", systemImage: "book.closed")
                } description: {
                    Text("\"\(searchText)\" için kitap bulunamadı.")
                } actions: {
                    Button("Manuel Ekle") { showManualEntry = true }
                        .buttonStyle(.borderedProminent)
                }
            }
            .listRowSeparator(.hidden)
        } else {
            Section {
                ForEach(searchResults) { item in
                    NavigationLink(destination: BookPreviewDetail(item: item, onAdd: { status in
                        addBook(item, status: status)
                    })) {
                        BookSearchRow(item: item) { status in
                            addBook(item, status: status)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Library Results Section

    @ViewBuilder
    private var libraryResultsSection: some View {
        if libraryResults.isEmpty {
            Section {
                ContentUnavailableView {
                    Label("Sonuç Yok", systemImage: "books.vertical")
                } description: {
                    Text("Kütüphanende \"\(searchText)\" ile eşleşen kitap yok.")
                }
            }
            .listRowSeparator(.hidden)
        } else {
            Section {
                ForEach(libraryResults) { book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        HStack(spacing: 12) {
                            Group {
                                if let data = book.coverImageData, let ui = UIImage(data: data) {
                                    Image(uiImage: ui)
                                        .resizable().aspectRatio(contentMode: .fill)
                                } else if let url = book.thumbnailURL {
                                    AsyncImage(url: url) { phase in
                                        if case .success(let img) = phase {
                                            img.resizable().aspectRatio(contentMode: .fill)
                                        } else {
                                            Color(uiColor: .tertiarySystemFill)
                                        }
                                    }
                                } else {
                                    Color(uiColor: .tertiarySystemFill)
                                        .overlay {
                                            Image(systemName: "book.closed").foregroundStyle(.secondary)
                                        }
                                }
                            }
                            .frame(width: 40, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 6))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(book.title).font(.subheadline.bold()).lineLimit(2)
                                if !book.authors.isEmpty {
                                    Text(book.authors.joined(separator: ", "))
                                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                }
                                HStack(spacing: 4) {
                                    Image(systemName: statusIcon(book.status))
                                        .font(.system(size: 9, weight: .bold))
                                    Text(LocalizedStringKey(book.status.rawValue))
                                        .font(.system(size: 10, weight: .semibold))
                                }
                                .foregroundStyle(statusColor(book.status))
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(statusColor(book.status).opacity(0.12))
                                .clipShape(Capsule())
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    private func statusIcon(_ status: ReadingStatus) -> String {
        switch status {
        case .wantToRead: return "bookmark.fill"
        case .reading:    return "book.fill"
        case .read:       return "checkmark.circle.fill"
        }
    }

    private func statusColor(_ status: ReadingStatus) -> Color {
        switch status {
        case .wantToRead: return .orange
        case .reading:    return .blue
        case .read:       return .green
        }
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

    // MARK: - Search (Google Books önce, OpenLibrary fallback)

    private func performSearch(query: String) {
        guard !query.isEmpty else { return }

        isLoading = true
        errorMessage = nil
        searchResults = []

        Task {
            do {
                // Google Books önce — description ve kapak içeriyor
                let googleResults = try await googleBooksAPI.searchBooks(query: query)
                if !googleResults.isEmpty {
                    await MainActor.run { searchResults = googleResults }
                } else {
                    // Fallback: OpenLibrary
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
                // Google Books API veya OpenLibrary genel hatası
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
