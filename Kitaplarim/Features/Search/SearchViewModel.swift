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
    var isRetrying = false
    var isLoadingNextPage = false
    var canLoadMore = false
    var searchResults: [BookItem] = []
    var searchError: AppError?
    var errorMessage: String? { searchError?.errorDescription }
    var nextPageError: AppError?
    var nextPageErrorMessage: String? { nextPageError?.errorDescription }
    var recentSearches: [RecentSearch] = []
    
    private let pageSize = 20
    private var currentOffset = 0
    private let searchService: BookSearchServiceProtocol
    private var searchTask: Task<Void, Never>?
    private var nextPageTask: Task<Void, Never>?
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
        nextPageTask?.cancel()
        isLoading = true
        isLoadingNextPage = false
        canLoadMore = false
        nextPageError = nil
        let didBegin = isBlocking
        if didBegin {
            BlockingLoadingCenter.shared.begin()
        }
        if !isRetrying {
            searchError = nil
        }
        lastSearchedQuery = trimmed
        currentOffset = 0
        
        let searchID = UUID()
        currentSearchID = searchID

        searchTask = Task {
            defer {
                if didBegin {
                    BlockingLoadingCenter.shared.end()
                }
                if self.currentSearchID == searchID {
                    self.isLoading = false
                    self.isRetrying = false
                }
            }

            if force {
                await searchService.resetCircuits()
                _ = await LibrarySyncService.shared.manualRetry()
            }

            // Check connectivity state: surface error immediately without hanging
            if let issue = LibrarySyncService.shared.connectionIssue {
                guard !Task.isCancelled, self.currentSearchID == searchID else { return }
                switch issue {
                case .wifiOff:
                    self.searchError = .networkUnavailable
                case .serverUnreachable:
                    self.searchError = .serverUnreachable
                }
                self.searchResults = []
                self.canLoadMore = false
                return
            }

            do {
                let results = try await searchService.search(query: trimmed, limit: self.pageSize, offset: 0)
                guard !Task.isCancelled, self.currentSearchID == searchID else { return }
                
                var seen = Set<String>()
                let deduped = results.filter { seen.insert($0.id).inserted }
                
                self.searchResults = deduped
                self.currentOffset = results.count
                self.canLoadMore = results.count >= self.pageSize
                self.searchError = nil
            } catch is CancellationError {
                // Ignore task cancellation
            } catch let appError as AppError {
                guard !Task.isCancelled, self.currentSearchID == searchID else { return }
                searchError = appError
                searchResults = []
                canLoadMore = false
            } catch {
                guard !Task.isCancelled, self.currentSearchID == searchID else { return }
                searchError = .serverUnreachable
                searchResults = []
                canLoadMore = false
            }
        }
    }

    func loadNextPage() {
        guard !isLoading, !isLoadingNextPage, canLoadMore, nextPageError == nil else { return }
        guard let query = lastSearchedQuery, !query.isEmpty, searchScope == .online else { return }
        
        let offset = currentOffset
        let searchID = currentSearchID
        isLoadingNextPage = true
        nextPageError = nil
        
        nextPageTask?.cancel()
        nextPageTask = Task {
            defer {
                if self.currentSearchID == searchID {
                    self.isLoadingNextPage = false
                }
            }
            
            do {
                let results = try await searchService.search(query: query, limit: self.pageSize, offset: offset)
                guard !Task.isCancelled, self.currentSearchID == searchID else { return }
                
                var existingIDs = Set(self.searchResults.map(\.id))
                let newUnique = results.filter { existingIDs.insert($0.id).inserted }
                
                self.searchResults.append(contentsOf: newUnique)
                self.currentOffset = offset + results.count
                self.canLoadMore = results.count >= self.pageSize
                self.nextPageError = nil
            } catch is CancellationError {
                // Ignore cancellation
            } catch let appError as AppError {
                guard !Task.isCancelled, self.currentSearchID == searchID else { return }
                self.nextPageError = appError
            } catch {
                guard !Task.isCancelled, self.currentSearchID == searchID else { return }
                self.nextPageError = .serverUnreachable
            }
        }
    }

    func retryNextPage() {
        nextPageError = nil
        loadNextPage()
    }
    func clearResults() {
        currentSearchID = UUID()
        searchTask?.cancel()
        nextPageTask?.cancel()
        searchResults = []
        lastSearchedQuery = nil
        searchError = nil
        nextPageError = nil
        isLoading = false
        isRetrying = false
        isLoadingNextPage = false
        canLoadMore = false
        currentOffset = 0
    }
    func retrySearch(isBlocking: Bool = false) {
        isRetrying = true
        nextPageError = nil
        currentOffset = 0
        let query = lastSearchedQuery ?? searchText
        search(query: query, force: true, isBlocking: isBlocking)
    }

    func handleConnectivityRestored() {
        guard searchScope == .online else { return }
        guard let error = searchError, isConnectionError(error) else { return }
        let query = lastSearchedQuery ?? searchText
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 3 else { return }
        retrySearch(isBlocking: false)
    }

    private func isConnectionError(_ error: AppError) -> Bool {
        switch error {
        case .networkUnavailable, .serverUnreachable, .timedOut:
            return true
        default:
            return false
        }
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
