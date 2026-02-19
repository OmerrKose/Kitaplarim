//
//  SearchViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import Foundation
import Combine
import SwiftUI

@MainActor
class SearchViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var searchResults: [BookItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var recentSearches: [String] = []

    private let api = OpenLibraryAPI()
    private var cancellables = Set<AnyCancellable>()
    private let recentSearchesKey = "recentSearches"

    init() {
        loadRecentSearches()

        // Debounce search
        $searchText
            .debounce(for: .seconds(0.3), scheduler: RunLoop.main)
            .removeDuplicates()
            .sink { [weak self] text in
                if text.isEmpty {
                    self?.searchResults = []
                    self?.errorMessage = nil
                } else if text.count > 2 {
                    self?.performSearch(query: text)
                }
            }
            .store(in: &cancellables)
    }

    func performSearch(query: String? = nil) {
        let text = query ?? searchText
        guard !text.isEmpty else { return }

        isLoading = true
        errorMessage = nil

        Task {
            do {
                let results = try await api.searchBooks(query: text)
                self.searchResults = results
            } catch {
                self.errorMessage = "Failed to search: \(error.localizedDescription)"
            }
            self.isLoading = false
        }
    }

    func search(for term: String) {
        searchText = term
        // Rely on debounce to trigger search to avoid double request
    }

    // MARK: - Recent Searches Persistence

    private func loadRecentSearches() {
        if let data = UserDefaults.standard.data(forKey: recentSearchesKey),
           let decoded = try? JSONDecoder().decode([String].self, from: data) {
            recentSearches = decoded
        }
    }

    private func saveRecentSearches() {
        if let encoded = try? JSONEncoder().encode(recentSearches) {
            UserDefaults.standard.set(encoded, forKey: recentSearchesKey)
        }
    }

    func addToRecentSearches(_ term: String) {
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

    func deleteRecentSearch(at offsets: IndexSet) {
        recentSearches.remove(atOffsets: offsets)
        saveRecentSearches()
    }

    func clearRecentSearches() {
        recentSearches.removeAll()
        saveRecentSearches()
    }
}
