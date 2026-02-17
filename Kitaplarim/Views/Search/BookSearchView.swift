//
//  BookSearchView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import VisionKit

struct BookSearchView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText = ""
    @State private var searchResults: [BookItem] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    @State private var showScanner = false
    @State private var scannedISBN: String?
    @State private var showManualEntry = false
    
    // Recent Searches Persistence
    @AppStorage("recentSearches") private var recentSearchesData: Data = Data()
    @State private var recentSearches: [String] = []
    
    private let api = GoogleBooksAPI()
    private static let decoder = JSONDecoder()
    private static let encoder = JSONEncoder()
    
    var body: some View {
        NavigationStack {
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
                    }
                } else {
                    // Recent Searches
                    if !recentSearches.isEmpty {
                        Section {
                            ForEach(recentSearches, id: \.self) { term in
                                Button {
                                    searchText = term
                                    performSearch()
                                } label: {
                                    HStack {
                                        Image(systemName: "clock.arrow.circlepath")
                                            .foregroundStyle(.secondary)
                                        Text(term)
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
                    }
                    
                    Section {
                        Button {
                            showManualEntry = true
                        } label: {
                            Label("Add Book Manually", systemImage: "square.and.pencil")
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search title, author, isbn...")
            .onSubmit(of: .search) {
                performSearch()
                addToRecentSearches(searchText)
            }
            .onChange(of: searchText) { oldValue, newValue in
                if newValue.isEmpty {
                    searchResults = []
                    errorMessage = nil
                } else if newValue.count > 3 {
                    // Auto-search
                    Task {
                        // Debounce slightly to avoid too many requests
                        try? await Task.sleep(nanoseconds: 500_000_000)
                        if searchText == newValue {
                            performSearch()
                        }
                    }
                }
            }
            .onChange(of: scannedISBN) { oldValue, newValue in
                if let isbn = newValue {
                    searchText = isbn
                    performSearch()
                    addToRecentSearches(isbn)
                }
            }
            .onAppear {
                loadRecentSearches()
            }
            .navigationTitle("Add Book")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showScanner = true
                    } label: {
                        Label("Scan Barcode", systemImage: "barcode.viewfinder")
                    }
                }
            }
            .sheet(isPresented: $showScanner) {
                if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                    ZStack(alignment: .topLeading) {
                        ScannerView(scannedCode: $scannedISBN, isScanning: $showScanner)
                            .ignoresSafeArea()
                        
                        Button {
                            showScanner = false
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title)
                                .foregroundStyle(.white)
                                .padding()
                        }
                    }
                } else {
                    Text("Camera access not available or supported.")
                }
            }
            .sheet(isPresented: $showManualEntry) {
                AddBookManualView()
            }
        }
    }
    
    private func performSearch() {
        guard !searchText.isEmpty else { return }
        
        isLoading = true
        errorMessage = nil
        searchResults = []
        
        Task {
            do {
                searchResults = try await api.searchBooks(query: searchText)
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
    
    // MARK: - Recent Searches Persistence
    
    private func loadRecentSearches() {
        if let decoded = try? Self.decoder.decode([String].self, from: recentSearchesData) {
            recentSearches = decoded
        }
    }
    
    private func saveRecentSearches() {
        if let encoded = try? Self.encoder.encode(recentSearches) {
            recentSearchesData = encoded
        }
    }
    
    private func addToRecentSearches(_ term: String) {
        guard !term.isEmpty else { return }
        if let index = recentSearches.firstIndex(of: term) {
            recentSearches.remove(at: index)
        }
        recentSearches.insert(term, at: 0)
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
