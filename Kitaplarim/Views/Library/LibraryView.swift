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
    
    @State private var viewModel = LibraryViewModel()

    @State private var showSearchSheet = false
    @State private var showScannerSheet = false
    @State private var showManualEntry = false
    @State private var scannerVM = ScannerViewModel()
    @State private var showScannedList = false
    @State private var showCameraDeniedAlert = false

    // Drag-and-drop state (grid)
    @State private var targetedBookID: UUID? = nil

    // Context menu navigation
    @State private var contextBookToDetail: Book? = nil
    @State private var contextBookToEdit: Book? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Grouping Selector Pills
                if !books.isEmpty {
                    groupingPicker
                }

                Group {
                    if viewModel.groupingMode != .all {
                        groupedSectionsView
                    } else if viewModel.isGridMode {
                        scrollGridView
                    } else {
                        List {
                            ForEach(viewModel.filteredBooks(books)) { book in
                                NavigationLink(destination: BookDetailView(book: book)) {
                                    LibraryBookRow(book: book, searchText: viewModel.searchText)
                                }
                            }
                            .onDelete(perform: deleteBooks)
                            .onMove { source, destination in
                                viewModel.moveBooks(viewModel.filteredBooks(books), from: source, to: destination)
                            }
                        }
                        .listStyle(.insetGrouped)
                    }
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Başlık, yazar veya yayınevi ara...")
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
                            Picker("Status", selection: $viewModel.selectedStatus) {
                                Text("All").tag(nil as ReadingStatus?)
                                ForEach(ReadingStatus.allCases) { status in
                                    Text(LocalizedStringKey(status.rawValue)).tag(status as ReadingStatus?)
                                }
                            }
                        }
                        if !viewModel.availableGenres(from: books).isEmpty {
                            Section("Filter by Genre") {
                                Picker("Genre", selection: $viewModel.selectedGenre) {
                                    Text("All").tag(nil as String?)
                                    ForEach(viewModel.availableGenres(from: books), id: \.self) { genre in
                                        Text(genre).tag(genre as String?)
                                    }
                                }
                            }
                        }
                        Section("Sort By") {
                            Picker("Sort", selection: $viewModel.sortOption) {
                                ForEach(LibraryViewModel.SortOption.allCases, id: \.self) { option in
                                    Text(LocalizedStringKey(option.rawValue)).tag(option)
                                }
                            }
                        }
                    } label: {
                        let isActive = viewModel.isFiltered
                        Label("Filter", systemImage: isActive
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(isActive ? AnyShapeStyle(.blue) : AnyShapeStyle(.primary))
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.toggleGridMode()
                    } label: {
                        Image(systemName: viewModel.isGridMode ? "list.bullet" : "square.grid.3x3")
                    }
                    .disabled(viewModel.groupingMode != .all)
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
                        Label {
                            Text("No Books Yet")
                        } icon: {
                            if #available(iOS 17.0, *) {
                                Image(systemName: "books.vertical.fill")
                                    .font(.system(size: 56))
                                    .foregroundStyle(.tertiary)
                                    .symbolEffect(.wiggle.byLayer, options: .repeating.speed(0.4))
                            } else {
                                Image(systemName: "books.vertical.fill")
                                    .font(.system(size: 56))
                                    .foregroundStyle(.tertiary)
                            }
                        }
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
                } else if viewModel.filteredBooks(books).isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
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
                BookFormView()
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
            .logViewAppearance("LibraryView")
        }
    }

    // MARK: - Grouping Selector Bar

    private var groupingPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LibraryViewModel.GroupingMode.allCases) { mode in
                    Button {
                        withAnimation(.spring(response: 0.25)) {
                            viewModel.groupingMode = mode
                        }
                    } label: {
                        Text(mode.rawValue)
                            .font(.caption.bold())
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(
                                viewModel.groupingMode == mode
                                    ? Color.indigo
                                    : Color(.secondarySystemGroupedBackground)
                            )
                            .foregroundStyle(viewModel.groupingMode == mode ? .white : .primary)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(viewModel.groupingMode == mode ? Color.clear : Color(.separator), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Color(.systemGroupedBackground))
    }

    // MARK: - Grouped View (Author, Publisher, Category)

    private var currentGroupedData: [(title: String, books: [Book])] {
        switch viewModel.groupingMode {
        case .byAuthor:
            return viewModel.groupedByAuthor(books)
        case .byPublisher:
            return viewModel.groupedByPublisher(books)
        case .byCategory:
            return viewModel.groupedByCategory(books)
        case .all:
            return []
        }
    }

    private var groupedSectionsView: some View {
        List {
            ForEach(currentGroupedData, id: \.title) { group in
                Section {
                    ForEach(group.books) { book in
                        NavigationLink(destination: BookDetailView(book: book)) {
                            LibraryBookRow(book: book, searchText: viewModel.searchText)
                        }
                    }
                } header: {
                    HStack {
                        Text(group.title)
                            .font(.subheadline.bold())
                            .foregroundStyle(.primary)
                        Spacer()
                        Text("\(group.books.count) kitap")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - Grid View

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var scrollGridView: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 12) {
                ForEach(viewModel.filteredBooks(books)) { book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        LibraryBookCard(book: book)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .scaleEffect(targetedBookID == book.id ? 1.05 : 1.0)
                            .shadow(color: targetedBookID == book.id ? .indigo.opacity(0.4) : .clear,
                                    radius: targetedBookID == book.id ? 8 : 0)
                            .animation(.spring(response: 0.2), value: targetedBookID)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button { contextBookToDetail = book } label: {
                            Label("Detayları Gör", systemImage: "book")
                        }
                        Button { contextBookToEdit = book } label: {
                            Label("Düzenle", systemImage: "pencil")
                        }
                        Divider()
                        Button(role: .destructive) {
                            modelContext.delete(book)
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                    }
                    .draggable(book.id.uuidString) {
                        LibraryBookCard(book: book).frame(width: 100).opacity(0.9)
                    }
                    .dropDestination(for: String.self) { items, _ in
                        targetedBookID = nil
                        guard let sourceIDStr = items.first,
                              let sourceID = UUID(uuidString: sourceIDStr),
                              let sourceBook = viewModel.filteredBooks(books).first(where: { $0.id == sourceID }),
                              sourceBook.id != book.id else { return false }
                        viewModel.swapSortOrder(source: sourceBook, target: book, in: viewModel.filteredBooks(books))
                        return true
                    } isTargeted: { isTargeted in
                        withAnimation(.spring(response: 0.2)) {
                            targetedBookID = isTargeted ? book.id : nil
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .animation(.spring(response: 0.3), value: viewModel.filteredBooks(books).map(\.id))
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

    private func deleteBooks(at offsets: IndexSet) {
        let filtered = viewModel.filteredBooks(books)
        for i in offsets {
            modelContext.delete(filtered[i])
        }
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
