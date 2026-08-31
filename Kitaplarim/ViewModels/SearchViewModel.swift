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
    static let shared = SearchViewModel()

    var searchText = ""
    var searchScope: SearchScope = .online
    var isLoading = false
    var searchResults: [BookItem] = []
    var errorMessage: String?
    var recentSearches: [RecentSearch] = []
    
    private let searchService: BookSearchServiceProtocol
    private var searchTask: Task<Void, Never>?
    private var lastSearchedQuery: String? = nil
    
    init(searchService: BookSearchServiceProtocol? = nil) {
        self.searchService = searchService ?? BookSearchService()
        loadRecentSearches()
    }
    
    // MARK: - Search
    
    func search(query: String, force: Bool = false) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, searchScope == .online else {
            if trimmed.isEmpty {
                clearResults()
            }
            return
        }
        
        // If results already exist for the same query and no error, retain them
        if !force && trimmed == lastSearchedQuery && !searchResults.isEmpty && errorMessage == nil {
            return
        }

        searchTask?.cancel()
        isLoading = true
        errorMessage = nil
        lastSearchedQuery = trimmed
        
        searchTask = Task {
            if force {
                await searchService.resetCircuits()
            }
            do {
                let results = try await searchService.search(query: trimmed)
                guard !Task.isCancelled else { return }
                searchResults = results
                errorMessage = nil
            } catch is CancellationError {
                // Ignore task cancellation
            } catch let appError as AppError {
                guard !Task.isCancelled else { return }
                errorMessage = appError.errorDescription
                searchResults = []
            } catch let urlError as URLError {
                guard !Task.isCancelled else { return }
                errorMessage = urlErrorMessage(urlError)
                searchResults = []
            } catch {
                guard !Task.isCancelled else { return }
                errorMessage = "Sonuç alınamadı. İnternet bağlantınızı kontrol edin."
                searchResults = []
            }
            if !Task.isCancelled {
                isLoading = false
            }
        }
    }
    
    func clearResults() {
        searchTask?.cancel()
        searchResults = []
        lastSearchedQuery = nil
        errorMessage = nil
        isLoading = false
    }
    
    func retrySearch() {
        errorMessage = nil
        lastSearchedQuery = nil
        search(query: searchText, force: true)
    }
    
    // MARK: - Add Book
    
    func addBook(_ item: BookItem, status: ReadingStatus, context: ModelContext) {
        let book = Book(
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
    
    private func loadRecentSearches() {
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
    
    private func urlErrorMessage(_ error: URLError) -> String {
        switch error.code {
        case .notConnectedToInternet: return "İnternet bağlantısı yok."
        case .timedOut:               return "Bağlantı zaman aşımına uğradı."
        case .cannotFindHost, .cannotConnectToHost: return "Sunucuya bağlanılamadı."
        default:                      return "Ağ hatası oluştu."
        }
    }
}
