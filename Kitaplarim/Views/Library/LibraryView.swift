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
    @State private var searchText = ""
    @State private var sortOption: SortOption = .dateAdded

    @State private var showSearchSheet = false
    @State private var showScannerSheet = false
    @State private var showManualEntry = false
    @State private var scannerVM = ScannerViewModel()
    @State private var showScannedList = false
    @State private var showCameraDeniedAlert = false
    enum SortOption: String, CaseIterable {
        case dateAdded = "Date Added"
        case name      = "Name"
        case rating    = "Rating"
    }

    var filteredBooks: [Book] {
        let filtered = books.filter { book in
            let statusMatch = selectedStatus == nil || book.status == selectedStatus
            let q = searchText.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            let searchMatch = searchText.isEmpty ||
                              book.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) ||
                              book.authors.contains { $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) }
            return statusMatch && searchMatch
        }
        switch sortOption {
        case .dateAdded: return filtered // already sorted by @Query
        case .name:      return filtered.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .rating:    return filtered.sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredBooks) { book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        LibraryBookRow(book: book, searchText: searchText)
                    }
                }
                .onDelete(perform: deleteBooks)
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Search in library")
            .navigationTitle("My Library")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        // Filter section
                        Section("Filter by Status") {
                            Picker("Status", selection: $selectedStatus) {
                                Text("All").tag(nil as ReadingStatus?)
                                ForEach(ReadingStatus.allCases) { status in
                                    Text(LocalizedStringKey(status.rawValue)).tag(status as ReadingStatus?)
                                }
                            }
                        }
                        // Sort section
                        Section("Sort By") {
                            Picker("Sort", selection: $sortOption) {
                                ForEach(SortOption.allCases, id: \.self) { option in
                                    Text(LocalizedStringKey(option.rawValue)).tag(option)
                                }
                            }
                        }
                    } label: {
                        let isActive = selectedStatus != nil || sortOption != .dateAdded
                        Label("Filter", systemImage: isActive
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(isActive ? AnyShapeStyle(.blue) : AnyShapeStyle(.primary))
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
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
                            Button {
                                showSearchSheet = true
                            } label: {
                                Label("Search Book", systemImage: "magnifyingglass")
                            }
                            
                            Button {
                                requestCameraAndOpenScanner()
                            } label: {
                                Label("Scan Barcode", systemImage: "barcode.viewfinder")
                            }
                            
                            Button {
                                showManualEntry = true
                            } label: {
                                Label("Add Manually", systemImage: "square.and.pencil")
                            }
                        } label: {
                            Text("Add Book")
                                .font(.headline)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else if filteredBooks.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .sheet(isPresented: $showSearchSheet) {
                NavigationStack {
                    BookSearchView()
                }
            }
            .sheet(isPresented: $showScannerSheet) {
                scannerSheet
            }
            .sheet(isPresented: $showScannedList) {
                ScannedBooksView(viewModel: scannerVM) {
                    // Reopen scanner after dismissing scanned books
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showScannerSheet = true
                    }
                }
            }
            .sheet(isPresented: $showManualEntry) {
                AddBookManualView()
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
            .onAppear {
                print("LibraryView opened")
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
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showScannedList = true
                    }
                },
                onDismiss: {
                    showScannerSheet = false
                }
            )
        } else {
            Text("Camera access not available or supported.")
        }
    }
    
    private func deleteBooks(offsets: IndexSet) {
        let idsToDelete = offsets.map { filteredBooks[$0].id }
        withAnimation {
            try? modelContext.delete(model: Book.self, where: #Predicate { book in
                idsToDelete.contains(book.id)
            })
        }
    }

    /// Checks camera permission before opening the scanner.
    /// - Authorized: opens immediately.
    /// - Not determined: requests permission, opens if granted.
    /// - Denied / restricted: shows an alert with a link to Settings.
    private func requestCameraAndOpenScanner() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            showScannerSheet = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted { showScannerSheet = true }
                    // If denied, the next call will hit .denied branch
                }
            }
        case .denied, .restricted:
            showCameraDeniedAlert = true
        @unknown default:
            showScannerSheet = true
        }
    }
}

// MARK: - Scanner Sheet View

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
            print("ScannerSheetView opened")
            startInactivityTimer()
            // Show warmup overlay then clear it after camera has time to init
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.easeOut(duration: 0.3)) {
                    isCameraReady = true
                }
            }
        }
        .onDisappear {
            print("ScannerSheetView closed")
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

    private func handleTimeoutClose() {
        if viewModel.scannedCount > 0 { onShowScannedList() } else { onDismiss() }
    }

    private func startInactivityTimer() {
        inactivityTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: false) { _ in
            showInactivityAlert = true
        }
    }
    private func stopInactivityTimer() {
        inactivityTimer?.invalidate()
        inactivityTimer = nil
    }
    private func resetInactivityTimer() {
        stopInactivityTimer()
        startInactivityTimer()
    }
}

// MARK: - Genie Animation Support

/// Represents a book card in flight during the genie animation
private struct FlyingBook: Identifiable {
    let id = UUID()
    let item: BookItem
}

/// A book card that animates from a start position to an end position (genie effect)
private struct GenieBookCard: View {
    let item: BookItem
    let startPosition: CGPoint
    let endPosition: CGPoint
    let onFinish: () -> Void

    @State private var offset: CGSize = .zero
    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 1.0
    @State private var rotation: Double = 0

    var body: some View {
        HStack(spacing: 8) {
            // Mini cover
            Group {
                if let url = item.thumbnailURL {
                    AsyncImage(url: url) { img in
                        img.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Color.gray.opacity(0.4)
                    }
                } else {
                    Color.gray.opacity(0.4)
                        .overlay(Image(systemName: "book.closed").foregroundStyle(.white))
                }
            }
            .frame(width: 28, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 4))

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.caption.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let author = item.authors.first {
                    Text(author)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(radius: 6)
        .scaleEffect(scale)
        .opacity(opacity)
        .rotationEffect(.degrees(rotation))
        .offset(offset)
        .position(startPosition)
        .onAppear {
            let dx = endPosition.x - startPosition.x
            let dy = endPosition.y - startPosition.y

            // Phase 1: slight pop up
            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                scale = 1.1
            }
            // Phase 2: fly to badge with squeeze
            withAnimation(.spring(response: 0.55, dampingFraction: 0.8).delay(0.15)) {
                offset = CGSize(width: dx, height: dy)
                scale = 0.15
                rotation = Double.random(in: -20...20)
            }
            // Phase 3: fade out
            withAnimation(.easeIn(duration: 0.15).delay(0.55)) {
                opacity = 0
            }
            // Cleanup
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
                onFinish()
            }
        }
    }
}
