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
    
    // Recent Searches Persistence
    @AppStorage("recentSearches") private var recentSearchesData: Data = Data()
    @State private var recentSearches: [RecentSearch] = []
    
    private let openLibraryAPI = OpenLibraryAPI()
    private let googleBooksAPI = GoogleBooksAPI()
    
    var body: some View {
        List {
            if !searchText.isEmpty {
                // Search Results
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, alignment: .center)
                        .listRowSeparator(.hidden)
                } else if let errorMessage = errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .listRowSeparator(.hidden)
                } else {
                    ForEach(searchResults) { item in
                        NavigationLink(destination: BookPreviewDetail(item: item, onAdd: { status in
                            addBook(item, status: status)
                        })) {
                            BookSearchRow(item: item) { status in
                                addBook(item, status: status)
                            }
                        }
                    }
                    
                    if searchResults.isEmpty && !isLoading && errorMessage == nil {
                        ContentUnavailableView {
                            Label("No Results", systemImage: "book.closed")
                        } description: {
                            Text("No books found for \"\(searchText)\".")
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
                if !recentSearches.isEmpty {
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
                                    Text(recent.displayText)
                                        .foregroundStyle(.primary)
                                }
                            }
                        }
                        .onDelete(perform: deleteRecentSearch)
                    } header: {
                        HStack {
                            Text("Recent Searches")
                            Spacer()
                            Button("Clear") {
                                clearRecentSearches()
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
        .searchable(text: $searchText, prompt: "Search title, author, isbn...")
        .onSubmit(of: .search) {
            addToRecentSearches(RecentSearch(displayText: searchText, query: searchText))
            // Only perform a new search if the query changed (avoids duplicate calls
            // when auto-trigger already ran for 3+ char input)
            guard searchText != activeQuery else { return }
            activeQuery = searchText
            performSearch(query: searchText)
        }
        .onChange(of: searchText) { oldValue, newValue in
            if newValue.isEmpty {
                searchResults = []
                errorMessage = nil
                activeQuery = ""
            } else if newValue.count > 3 && activeQuery.isEmpty {
                Task {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    if searchText == newValue {
                        activeQuery = newValue
                        performSearch(query: newValue)
                    }
                }
            }
        }
        .onAppear {
            print("BookSearchView opened")
            loadRecentSearches()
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
    
    // MARK: - Search
    
    private func performSearch(query: String) {
        guard !query.isEmpty else { return }

        isLoading = true
        errorMessage = nil
        searchResults = []

        Task {
            do {
                let openLibResults = try await openLibraryAPI.searchBooks(query: query)
                if openLibResults.isEmpty {
                    // Fallback: Open Library had no results — try Google Books
                    searchResults = try await googleBooksAPI.searchBooks(query: query)
                } else {
                    searchResults = openLibResults
                }
            } catch {
                errorMessage = "Failed to search: \(error.localizedDescription)"
            }
            isLoading = false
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
        print("Added book: \(newBook.title) as \(status.rawValue)")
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
        if recentSearches.count > 10 {
            recentSearches.removeLast()
        }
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
