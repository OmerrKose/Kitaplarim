//
//  LibraryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import VisionKit
import AVFoundation

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.addedDate, order: .reverse) private var books: [Book]
    @State private var selectedStatus: ReadingStatus?
    @State private var selectedGenre: String?
    @State private var searchText = ""
    @State private var sortOption: SortOption = .dateAdded

    @State private var showSearchSheet = false
    @State private var showScannerSheet = false
    @State private var showManualEntry = false
    @State private var scannerVM = ScannerViewModel()
    @State private var showScannedList = false
    @State private var showCameraDeniedAlert = false

    // Drag-and-drop state (grid)
    @State private var draggingBookID: UUID? = nil
    @State private var targetedBookID: UUID? = nil

    // Context menu navigation
    @State private var contextBookToDetail: Book? = nil
    @State private var contextBookToEdit: Book? = nil

    enum SortOption: String, CaseIterable {
        case dateAdded = "Date Added"
        case name      = "Name"
        case rating    = "Rating"
        case manual    = "Manuel Sıra"
    }

    @AppStorage("libraryViewMode") private var isGridMode: Bool = false

    var availableGenres: [String] {
        let all = books.compactMap(\.genre).filter { !$0.isEmpty }
        return Array(Set(all)).sorted()
    }

    var filteredBooks: [Book] {
        let filtered = books.filter { book in
            let statusMatch = selectedStatus == nil || book.status == selectedStatus
            let genreMatch  = selectedGenre  == nil || book.genre  == selectedGenre

            // Search matches: title, authors, AND publisher name
            let q = searchText.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            let searchMatch = searchText.isEmpty ||
                book.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) ||
                book.authors.contains {
                    $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
                } ||
                (book.publisher ?? "").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)

            return statusMatch && genreMatch && searchMatch
        }
        switch sortOption {
        case .dateAdded: return filtered
        case .name:      return filtered.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .rating:    return filtered.sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
        case .manual:    return filtered.sorted { ($0.manualSortOrder ?? Int.max) < ($1.manualSortOrder ?? Int.max) }
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isGridMode {
                    scrollGridView
                } else {
                    List {
                        ForEach(filteredBooks) { book in
                            NavigationLink(destination: BookDetailView(book: book)) {
                                LibraryBookRow(book: book, searchText: searchText)
                            }
                        }
                        .onDelete(perform: deleteBooks)
                        .onMove(perform: moveBooks)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .searchable(text: $searchText, prompt: "Başlık, yazar veya yayınevi ara...")
            // Context menu navigation destinations
            .navigationDestination(item: $contextBookToDetail) { book in
                BookDetailView(book: book)
            }
            .navigationDestination(item: $contextBookToEdit) { book in
                BookFormView(book: book)
            }
            .navigationTitle("Kütüphanem")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Section("Filter by Status") {
                            Picker("Status", selection: $selectedStatus) {
                                Text("All").tag(nil as ReadingStatus?)
                                ForEach(ReadingStatus.allCases) { status in
                                    Text(LocalizedStringKey(status.rawValue)).tag(status as ReadingStatus?)
                                }
                            }
                        }
                        if !availableGenres.isEmpty {
                            Section("Filter by Genre") {
                                Picker("Genre", selection: $selectedGenre) {
                                    Text("All").tag(nil as String?)
                                    ForEach(availableGenres, id: \.self) { genre in
                                        Text(genre).tag(genre as String?)
                                    }
                                }
                            }
                        }
                        Section("Sort By") {
                            Picker("Sort", selection: $sortOption) {
                                ForEach(SortOption.allCases, id: \.self) { option in
                                    Text(LocalizedStringKey(option.rawValue)).tag(option)
                                }
                            }
                        }
                    } label: {
                        let isActive = selectedStatus != nil || selectedGenre != nil || sortOption != .dateAdded
                        Label("Filter", systemImage: isActive
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(isActive ? AnyShapeStyle(.blue) : AnyShapeStyle(.primary))
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) { isGridMode.toggle() }
                    } label: {
                        Image(systemName: isGridMode ? "list.bullet" : "square.grid.3x3")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { showSearchSheet  = true } label: {
                            Label("Search Book",   systemImage: "magnifyingglass")
                        }
                        Button { requestCameraAndOpenScanner() } label: {
                            Label("Scan Barcode",  systemImage: "barcode.viewfinder")
                        }
                        Button { showManualEntry  = true } label: {
                            Label("Add Manually",  systemImage: "square.and.pencil")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .overlay {
                if books.isEmpty {
                    ContentUnavailableView {
                        Label("No Books Yet", systemImage: "books.vertical.fill")
                    } description: {
                        Text("Tap + to search, scan, or manually add books.")
                    } actions: {
                        Menu {
                            Button { showSearchSheet = true } label: {
                                Label("Search Book", systemImage: "magnifyingglass")
                            }
                            Button { requestCameraAndOpenScanner() } label: {
                                Label("Scan Barcode", systemImage: "barcode.viewfinder")
                            }
                            Button { showManualEntry = true } label: {
                                Label("Add Manually", systemImage: "square.and.pencil")
                            }
                        } label: {
                            Text("Add Book")
                                .font(.headline)
                                .padding(.horizontal, 20).padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else if filteredBooks.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .sheet(isPresented: $showSearchSheet) {
                NavigationStack { BookSearchView() }
            }
            .sheet(isPresented: $showScannerSheet) { scannerSheet }
            .sheet(isPresented: $showScannedList) {
                ScannedBooksView(viewModel: scannerVM) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showScannerSheet = true }
                }
            }
            .sheet(isPresented: $showManualEntry) {
                BookFormView()          // ← unified form, add mode
            }
            .alert("Camera Access Required", isPresented: $showCameraDeniedAlert) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Camera access is needed to scan barcodes. Please enable it in Settings > Kitaplarim > Camera.")
            }
            .onAppear { print("LibraryView opened") }
        }
    }

    // MARK: - Grid with Drag-and-Drop

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var scrollGridView: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 12) {
                ForEach(filteredBooks) { book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        LibraryBookCard(book: book)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .scaleEffect(targetedBookID == book.id ? 1.05 : 1.0)
                            .shadow(color: targetedBookID == book.id ? .indigo.opacity(0.4) : .clear,
                                    radius: targetedBookID == book.id ? 8 : 0)
                            .animation(.spring(response: 0.2), value: targetedBookID)
                    }
                    .buttonStyle(.plain)
                    // iOS ana ekranı tarzı basilı tutunca context menu
                    // Not: contextMenu içinde NavigationLink ikonu gizliyor;
                    // Button + @State + navigationDestination kullanıyız.
                    .contextMenu {
                        Button {
                            contextBookToDetail = book
                        } label: {
                            Label("Detay", systemImage: "book.open")
                        }
                        Button {
                            contextBookToEdit = book
                        } label: {
                            Label("Düzenle", systemImage: "pencil")
                        }
                        Divider()
                        Button(role: .destructive) {
                            withAnimation { modelContext.delete(book) }
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                    }
                    .draggable(book.id.uuidString) {
                        // Drag preview küçük kart — kaynağı gri yapmıyoruz
                        LibraryBookCard(book: book)
                            .frame(width: 100)
                            .opacity(0.92)
                    }
                    .dropDestination(for: String.self) { items, _ in
                        targetedBookID = nil
                        draggingBookID = nil
                        guard let srcStr = items.first,
                              let srcID  = UUID(uuidString: srcStr),
                              let srcBook = filteredBooks.first(where: { $0.id == srcID }),
                              srcBook.id != book.id else { return false }
                        swapSortOrder(source: srcBook, target: book)
                        return true
                    } isTargeted: { isTargeted in
                        withAnimation(.spring(response: 0.2)) {
                            targetedBookID = isTargeted ? book.id : nil
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .animation(.spring(response: 0.3), value: filteredBooks.map(\.id))
        }
    }

    // MARK: - Scanner Sheet

    @ViewBuilder
    private var scannerSheet: some View {
        if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
            ScannerSheetView(
                viewModel: scannerVM,
                isScanning: $showScannerSheet,
                onShowScannedList: {
                    showScannerSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showScannedList = true }
                },
                onDismiss: { showScannerSheet = false }
            )
        } else {
            Text("Kamera erişimi mevcut değil veya desteklenmiyor.")
        }
    }

    // MARK: - Helpers

    private func deleteBooks(offsets: IndexSet) {
        withAnimation {
            for index in offsets { modelContext.delete(filteredBooks[index]) }
        }
    }

    private func moveBooks(from source: IndexSet, to destination: Int) {
        var ordered = filteredBooks
        ordered.move(fromOffsets: source, toOffset: destination)
        for (i, book) in ordered.enumerated() { book.manualSortOrder = i }
        sortOption = .manual
    }

    private func swapSortOrder(source: Book, target: Book) {
        let currentOrder = filteredBooks
        for (i, b) in currentOrder.enumerated() {
            if b.manualSortOrder == nil { b.manualSortOrder = i }
        }
        let tmp = source.manualSortOrder ?? 0
        source.manualSortOrder = target.manualSortOrder ?? 0
        target.manualSortOrder = tmp
        sortOption = .manual
    }

    private func requestCameraAndOpenScanner() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:      showScannerSheet = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { if granted { showScannerSheet = true } }
            }
        case .denied, .restricted: showCameraDeniedAlert = true
        @unknown default:      showScannerSheet = true
        }
    }
}
