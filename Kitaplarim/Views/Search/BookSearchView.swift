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
    
    @StateObject private var viewModel = SearchViewModel()
    
    @State private var showScanner = false
    @State private var scannedISBN: String?
    @State private var showManualEntry = false
    
    var body: some View {
        NavigationStack {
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
                    }
                } else {
                    // Recent Searches
                    if !viewModel.recentSearches.isEmpty {
                        Section {
                            ForEach(viewModel.recentSearches, id: \.self) { term in
                                Button {
                                    viewModel.search(for: term)
                                } label: {
                                    HStack {
                                        Image(systemName: "clock.arrow.circlepath")
                                            .foregroundStyle(.secondary)
                                        Text(term)
                                            .foregroundStyle(.primary)
                                    }
                                }
                            }
                            .onDelete { offsets in
                                viewModel.deleteRecentSearch(at: offsets)
                            }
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
            .searchable(text: $viewModel.searchText, prompt: "Search title, author, isbn...")
            .onSubmit(of: .search) {
                viewModel.performSearch()
                viewModel.addToRecentSearches(viewModel.searchText)
            }
            .onChange(of: scannedISBN) { oldValue, newValue in
                if let isbn = newValue {
                    viewModel.search(for: isbn)
                    viewModel.addToRecentSearches(isbn)
                }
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
}
