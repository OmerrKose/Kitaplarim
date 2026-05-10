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
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var viewModel = SearchViewModel()
    @State private var scannerVM = ScannerViewModel()
    
    @State private var showScanner = false
    @State private var showScannedList = false
    @State private var showManualEntry = false
    @State private var showCameraDeniedAlert = false
    
    var body: some View {
        List {
            if !viewModel.searchText.isEmpty {
                // Search Results
                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, alignment: .center)
                        .listRowSeparator(.hidden)
                } else if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .listRowSeparator(.hidden)
                } else {
                    ForEach(viewModel.searchResults) { item in
                        NavigationLink(destination: BookPreviewDetail(item: item, onAdd: { status in
                            addBook(item, status: status)
                        })) {
                            BookSearchRow(item: item) { status in
                                addBook(item, status: status)
                            }
                        }
                    }
                    
                    if viewModel.searchResults.isEmpty && !viewModel.isLoading && viewModel.errorMessage == nil {
                        ContentUnavailableView {
                            Label("No Results", systemImage: "book.closed")
                        } description: {
                            Text("No books found for \"\(viewModel.searchText)\".")
                        } actions: {
                            Button("Add Manually") {
                                showManualEntry = true
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .listRowSeparator(.hidden)
                    }
                }
            } else {
                // Recent Searches
                if !viewModel.recentSearches.isEmpty {
                    Section {
                        ForEach(viewModel.recentSearches) { recent in
                            Button {
                                viewModel.searchText = recent.displayText
                                viewModel.performSearch(query: recent.query)
                            } label: {
                                HStack {
                                    Image(systemName: "clock.arrow.circlepath")
                                        .foregroundStyle(.secondary)
                                    Text(recent.displayText)
                                        .foregroundStyle(.primary)
                                }
                            }
                        }
                        .onDelete(perform: viewModel.deleteRecentSearch)
                    } header: {
                        HStack {
                            Text("Recent Searches")
                            Spacer()
                            Button("Clear") {
                                viewModel.clearRecentSearches()
                            }
                            .font(.caption)
                        }
                    }
                } else {
                    ContentUnavailableView {
                        Label("Search Books", systemImage: "magnifyingglass")
                    } description: {
                        Text("Search title, author or ISBN to find and add books to your library.")
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
            }
        }
        .searchable(text: $viewModel.searchText, prompt: "Search title, author, isbn...")
        .onSubmit(of: .search) {
            viewModel.addToRecentSearches(RecentSearch(displayText: viewModel.searchText, query: viewModel.searchText))
            // Only perform a new search if the query changed (avoids duplicate calls
            // when auto-trigger already ran for 3+ char input)
            guard viewModel.searchText != viewModel.activeQuery else { return }
            viewModel.performSearch(query: viewModel.searchText)
        }
        .onChange(of: viewModel.searchText) { _, _ in
            viewModel.handleSearchTextChange()
        }
        .navigationTitle("Search Books")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    requestCameraAndOpenScanner()
                } label: {
                    Image(systemName: "barcode.viewfinder")
                }
                Button {
                    showManualEntry = true
                } label: {
                    Image(systemName: "square.and.pencil")
                }
            }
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
        .sheet(isPresented: $showScanner) {
            scannerSheet
        }
        .sheet(isPresented: $showScannedList) {
            ScannedBooksView(viewModel: scannerVM) {
                // Reopen scanner after dismissing scanned books
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showScanner = true
                }
            }
        }
        .sheet(isPresented: $showManualEntry) {
            AddBookManualView()
        }
    }
    
    
    // MARK: - Camera

    private func requestCameraAndOpenScanner() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            showScanner = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted { self.showScanner = true }
                }
            }
        case .denied, .restricted:
            showCameraDeniedAlert = true
        @unknown default:
            showScanner = true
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
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showScannedList = true
                    }
                },
                onDismiss: {
                    showScanner = false
                }
            )
        } else {
            Text("Camera access not available or supported.")
        }
    }
    
    // MARK: - Persistence
    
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
        #if DEBUG
        print("Added book: \(newBook.title) as \(status.rawValue)")
        #endif
    }
}
