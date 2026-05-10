//
//  SearchViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import Foundation
import Observation

/// ViewModel for managing book search and recent search persistence.
@Observable
class SearchViewModel {
    var searchText = ""
    var searchResults: [BookItem] = []
    var isLoading = false
    var errorMessage: String?
    var recentSearches: [RecentSearch] = []
    var activeQuery = ""

    private let api = OpenLibraryAPI()
    private let recentSearchesKey = "recentSearches"
    private var searchTask: Task<Void, Never>?

    private static let decoder = JSONDecoder()
    private static let encoder = JSONEncoder()

    init() {
        loadRecentSearches()
    }

    /// Performs a book search using the provided query.
    /// Cancels any ongoing search tasks.
    /// - Parameter query: The search term
    func performSearch(query: String) {
        guard !query.isEmpty else { return }

        activeQuery = query
        isLoading = true
        errorMessage = nil

        searchTask?.cancel()
        searchTask = Task { @MainActor in
            do {
                let results = try await api.searchBooks(query: query)
                if !Task.isCancelled {
                    self.searchResults = results
                    self.isLoading = false
                }
            } catch {
                if !Task.isCancelled {
                    self.errorMessage = "Failed to search: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }

    /// Handles changes to the search text, implementing debounced auto-search.
    func handleSearchTextChange() {
        if searchText.isEmpty {
            searchResults = []
            errorMessage = nil
            activeQuery = ""
            searchTask?.cancel()
        } else if searchText.count > 3 && activeQuery.isEmpty {
            let currentText = searchText
            searchTask?.cancel()
            searchTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 500_000_000)
                if !Task.isCancelled && searchText == currentText {
                    performSearch(query: currentText)
                }
            }
        }
    }

    // MARK: - Recent Searches Persistence

    private func loadRecentSearches() {
        if let data = UserDefaults.standard.data(forKey: recentSearchesKey),
           let decoded = try? Self.decoder.decode([RecentSearch].self, from: data) {
            recentSearches = decoded
        }
    }

    private func saveRecentSearches() {
        if let encoded = try? Self.encoder.encode(recentSearches) {
            UserDefaults.standard.set(encoded, forKey: recentSearchesKey)
        }
    }

    /// Adds a search term to the recent searches list, enforcing a limit of 10 items.
    /// - Parameter recent: The RecentSearch entry to add
    func addToRecentSearches(_ recent: RecentSearch) {
        recentSearches.removeAll { $0.query == recent.query }
        recentSearches.insert(recent, at: 0)
        if recentSearches.count > 10 {
            recentSearches.removeLast()
        }
        saveRecentSearches()
    }

    /// Deletes recent searches at the specified offsets.
    func deleteRecentSearch(at offsets: IndexSet) {
        recentSearches.remove(atOffsets: offsets)
        saveRecentSearches()
    }

    /// Clears all recent searches.
    func clearRecentSearches() {
        recentSearches.removeAll()
        saveRecentSearches()
    }
}
