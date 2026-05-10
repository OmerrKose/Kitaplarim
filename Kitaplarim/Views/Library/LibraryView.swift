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

            // Search matches utilizing domain model logic
            let searchMatch = book.matches(query: searchText)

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

struct ScannerSheetView: View {
    let viewModel: ScannerViewModel
    @Binding var isScanning: Bool
    let onShowScannedList: () -> Void
    let onDismiss: () -> Void

    @State private var inactivityTimer: Timer?
    @State private var showInactivityAlert = false

    // Genie animation state
    @State private var flyingBooks: [FlyingBook] = []
    @State private var badgeFrame: CGRect = .zero
    @State private var isCameraReady = false

    // Viewfinder dimensions
    private let viewfinderWidth: CGFloat = 280
    private let viewfinderHeight: CGFloat = 180
    private let cornerRadius: CGFloat = 16

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Camera
                ScannerView(viewModel: viewModel, isScanning: $isScanning)
                    .ignoresSafeArea()

                // Camera warmup overlay
                if !isCameraReady {
                    Color.black.ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.4)
                        Text("Starting camera...")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }

                // Dimmed overlay with precise cutout
                let centerX = geometry.size.width / 2
                let centerY = geometry.size.height / 2

                ZStack {
                    Color.black.opacity(0.5).ignoresSafeArea()
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .frame(width: viewfinderWidth, height: viewfinderHeight)
                        .position(x: centerX, y: centerY)
                        .blendMode(.destinationOut)
                }
                .compositingGroup()
                .allowsHitTesting(false)

                // White border
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(.white, lineWidth: 3)
                    .frame(width: viewfinderWidth, height: viewfinderHeight)
                    .position(x: centerX, y: centerY)
                    .shadow(color: .white.opacity(0.5), radius: 8)
                    .allowsHitTesting(false)

                // UI Controls
                VStack {
                    HStack {
                        Button { onDismiss() } label: {
                            Image(systemName: "xmark.circle")
                                .font(.largeTitle)
                                .foregroundStyle(.white.opacity(0.9))
                                .shadow(radius: 4)
                        }
                        .padding()
                        Spacer()
                        if viewModel.isLookingUp {
                            ProgressView().tint(.white).padding()
                        }
                    }

                    Spacer()

                    // Scanned Books badge — capture its frame for genie target
                    Button { onShowScannedList() } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "books.vertical")
                            Text("Scanned Books").fontWeight(.semibold)
                            if viewModel.scannedCount > 0 {
                                Text("\(viewModel.scannedCount)")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(.white.opacity(0.3))
                                    .clipShape(Capsule())
                            }
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        .shadow(radius: 4)
                    }
                    .background(
                        GeometryReader { bp in
                            Color.clear.onAppear {
                                badgeFrame = bp.frame(in: .global)
                            }
                        }
                    )
                    .padding(.bottom, 40)

                    if let error = viewModel.lastError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(.red.opacity(0.8))
                            .cornerRadius(8)
                            .padding(.bottom, 8)
                    }
                }

                // Genie flying book cards
                ForEach(flyingBooks) { fb in
                    GenieBookCard(
                        item: fb.item,
                        startPosition: CGPoint(x: centerX, y: centerY),
                        endPosition: CGPoint(
                            x: badgeFrame.midX - geometry.frame(in: .global).minX,
                            y: badgeFrame.midY - geometry.frame(in: .global).minY
                        ),
                        onFinish: {
                            flyingBooks.removeAll { $0.id == fb.id }
                        }
                    )
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            startInactivityTimer()
            // Show warmup overlay then clear it after camera has time to init
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.easeOut(duration: 0.3)) {
                    isCameraReady = true
                }
            }
        }
        .onDisappear {
            stopInactivityTimer()
        }
        .onChange(of: viewModel.scannedCount) { oldValue, newValue in
            if newValue > oldValue, let lastBook = viewModel.scannedBooks.last {
                resetInactivityTimer()
                // Trigger genie animation for the new book
                let fb = FlyingBook(item: lastBook)
                flyingBooks.append(fb)
            }
        }
        .alert("Scanner Inactive", isPresented: $showInactivityAlert) {
            Button("Keep Scanning") { resetInactivityTimer() }
            Button("Close", role: .cancel) { handleTimeoutClose() }
        } message: {
            Text("No barcode has been scanned for 30 seconds. Would you like to continue?")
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
