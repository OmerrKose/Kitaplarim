//
//  SearchViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 17.02.2026.
//

import SwiftUI
import SwiftData
import Observation

// Arama kapsamı
enum SearchScope: String, CaseIterable, Identifiable {
    case online  = "Çevrimiçi"
    case library = "Kütüphanem"
    var id: String { rawValue }
}

@Observable
@MainActor
final class SearchViewModel {

    var searchText = ""
    var searchScope: SearchScope = .online
    var isLoading = false
    var searchResults: [BookItem] = []
    var searchError: AppError?
    var errorMessage: String? { searchError?.errorDescription }
    var recentSearches: [RecentSearch] = []
    
    private let searchService: BookSearchServiceProtocol
    private var searchTask: Task<Void, Never>?
    private var lastSearchedQuery: String? = nil
    private var currentSearchID = UUID()
    init(searchService: BookSearchServiceProtocol? = nil) {
        self.searchService = searchService ?? BookSearchService()
        loadRecentSearches()
    }
    
    // MARK: - Search
    
    func search(query: String, force: Bool = false, isBlocking: Bool = false) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, searchScope == .online else {
            if trimmed.isEmpty {
                clearResults()
            }
            return
        }
        
        guard trimmed.count >= 3 else {
            clearResults() // 3 karakterden azsa listeyi boşalt
            return
        }
        
        // If results already exist for the same query and no error, retain them
        if !force && trimmed == lastSearchedQuery && !searchResults.isEmpty && searchError == nil {
            return
        }

        searchTask?.cancel()
        isLoading = true
        let didBegin = isBlocking
        if didBegin {
            BlockingLoadingCenter.shared.begin()
        }
        searchError = nil
        lastSearchedQuery = trimmed
        
        let searchID = UUID()
        currentSearchID = searchID

        searchTask = Task {
            defer {
                if didBegin {
                    BlockingLoadingCenter.shared.end()
                }
                if self.currentSearchID == searchID {
                    self.isLoading = false
                }
            }

            if force {
                await searchService.resetCircuits()
                _ = await LibrarySyncService.shared.checkConnectivityAndServer()
            }

            // Check connectivity state: surface error immediately without hanging
            if let issue = LibrarySyncService.shared.connectionIssue {
                guard !Task.isCancelled else { return }
                switch issue {
                case .wifiOff:
                    self.searchError = .networkUnavailable
                case .serverUnreachable:
                    self.searchError = .serverUnreachable
                }
                self.searchResults = []
                return
            }

            do {
                let results = try await searchService.search(query: trimmed)
                guard !Task.isCancelled else { return }
                searchResults = results
                searchError = nil
            } catch is CancellationError {
                // Ignore task cancellation
            } catch let appError as AppError {
                guard !Task.isCancelled else { return }
                searchError = appError
                searchResults = []
            } catch {
                guard !Task.isCancelled else { return }
                searchError = .serverUnreachable
                searchResults = []
            }
        }
    }
    
    func clearResults() {
        currentSearchID = UUID()
        searchTask?.cancel()
        searchResults = []
        lastSearchedQuery = nil
        searchError = nil
        isLoading = false
    }
    func retrySearch(isBlocking: Bool = true) {
        searchError = nil
        lastSearchedQuery = nil
        search(query: searchText, force: true, isBlocking: isBlocking)
    }
    
    // MARK: - Add Book
    
    func addBook(_ item: BookItem, status: ReadingStatus, context: ModelContext) {
        let book = item.toBook(status: status)
        context.insert(book)
        HapticManager.notification(.success)
    }
    
    func changeStatus(_ book: Book, to status: ReadingStatus) {
        withAnimation(AppAnimation.statusChange) {
            book.status = status
        }
    }
    
    // MARK: - Recent Searches
    
    func addToRecentSearches(_ query: String) {
        let recent = RecentSearch(displayText: query, query: query)
        recentSearches.removeAll { $0.query == recent.query }
        recentSearches.insert(recent, at: 0)
        if recentSearches.count > 10 { recentSearches.removeLast() }
        saveRecentSearches()
    }
    
    func clearRecentSearches() {
        recentSearches.removeAll()
        saveRecentSearches()
    }
    
    func deleteRecentSearch(at offsets: IndexSet) {
        recentSearches.remove(atOffsets: offsets)
        saveRecentSearches()
    }
    
    // MARK: - Private
    
    func loadRecentSearches() {
        if let data = UserDefaults.standard.data(forKey: "recentSearches"),
           let decoded = try? JSONDecoder().decode([RecentSearch].self, from: data) {
            recentSearches = decoded
        }
    }
    
    private func saveRecentSearches() {
        if let data = try? JSONEncoder().encode(recentSearches) {
            UserDefaults.standard.set(data, forKey: "recentSearches")
        }
    }
}
