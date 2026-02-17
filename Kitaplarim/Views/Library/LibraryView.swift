//
//  LibraryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import VisionKit

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.addedDate, order: .reverse) private var books: [Book]
    @State private var selectedStatus: ReadingStatus?
    @State private var searchText = ""
    
    @State private var showSearchSheet = false
    @State private var showScannerSheet = false
    @State private var showManualEntry = false
    @State private var scannerVM = ScannerViewModel()
    @State private var showScannedList = false
    
    var filteredBooks: [Book] {
        books.filter { book in
            let statusMatch = selectedStatus == nil || book.status == selectedStatus
            let searchMatch = searchText.isEmpty || 
                              book.title.localizedCaseInsensitiveContains(searchText) || 
                              book.authors.contains { $0.localizedCaseInsensitiveContains(searchText) }
            return statusMatch && searchMatch
        }
    }
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredBooks) { book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        LibraryBookRow(book: book)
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
                        Picker("Status", selection: $selectedStatus) {
                            Text("All").tag(nil as ReadingStatus?)
                            ForEach(ReadingStatus.allCases) { status in
                                Text(status.rawValue).tag(status as ReadingStatus?)
                            }
                        }
                    } label: {
                        Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
                            .foregroundStyle(selectedStatus == nil ? AnyShapeStyle(.primary) : AnyShapeStyle(.blue))
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showSearchSheet = true
                        } label: {
                            Label("Search Book", systemImage: "magnifyingglass")
                        }
                        
                        Button {
                            showScannerSheet = true
                        } label: {
                            Label("Scan Barcode", systemImage: "barcode.viewfinder")
                        }
                        
                        Button {
                            showManualEntry = true
                        } label: {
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
                                showScannerSheet = true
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
        withAnimation {
            for index in offsets {
                modelContext.delete(filteredBooks[index])
            }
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
    
    // Viewfinder dimensions
    private let viewfinderWidth: CGFloat = 280
    private let viewfinderHeight: CGFloat = 180
    private let cornerRadius: CGFloat = 16
    
    var body: some View {
        ZStack {
            ScannerView(viewModel: viewModel, isScanning: $isScanning)
                .ignoresSafeArea()
            
            // Dimmed overlay with precise cutout
            GeometryReader { geometry in
                let screenWidth = geometry.size.width
                let screenHeight = geometry.size.height
                let centerX = screenWidth / 2
                let centerY = screenHeight / 2
                
                // Dark overlay with cutout
                ZStack {
                    // Full dark overlay
                    Color.black.opacity(0.5)
                        .ignoresSafeArea()
                    
                    // Cutout for scanning area
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .frame(width: viewfinderWidth, height: viewfinderHeight)
                        .position(x: centerX, y: centerY)
                        .blendMode(.destinationOut)
                }
                .compositingGroup()
                
                // White border frame
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(.white, lineWidth: 3)
                    .frame(width: viewfinderWidth, height: viewfinderHeight)
                    .position(x: centerX, y: centerY)
                    .shadow(color: .white.opacity(0.5), radius: 8)
            }
            .allowsHitTesting(false)
            
            VStack {
                HStack {
                    Button {
                        onDismiss()
                    } label: {
                        Image(systemName: "xmark.circle")
                            .font(.largeTitle)
                            .foregroundStyle(.white.opacity(0.9))
                            .shadow(radius: 4)
                    }
                    .padding()
                    
                    Spacer()
                    
                    if viewModel.isLookingUp {
                        ProgressView()
                            .tint(.white)
                            .padding()
                    }
                }
                
                Spacer()
                
                Button {
                    onShowScannedList()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "books.vertical")
                        Text("Scanned Books")
                            .fontWeight(.semibold)
                        if viewModel.scannedCount > 0 {
                            Text("\(viewModel.scannedCount)")
                                .font(.caption)
                                .fontWeight(.bold)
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
        }
        .onAppear {
            print("ScannerSheetView opened")
            startInactivityTimer()
        }
        .onDisappear {
            print("ScannerSheetView closed")
            stopInactivityTimer()
        }
        .onChange(of: viewModel.scannedCount) { oldValue, newValue in
            // Reset timer on each scan
            if newValue > oldValue {
                resetInactivityTimer()
            }
        }
        .alert("Scanner Inactive", isPresented: $showInactivityAlert) {
            Button("Keep Scanning") {
                resetInactivityTimer()
            }
            Button("Close", role: .cancel) {
                handleTimeoutClose()
            }
        } message: {
            Text("No barcode has been scanned for 30 seconds. Would you like to continue?")
        }
    }
    
    private func handleTimeoutClose() {
        // If books were scanned, show scanned list; otherwise just dismiss
        if viewModel.scannedCount > 0 {
            onShowScannedList()
        } else {
            onDismiss()
        }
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
