//
//  BookSearchService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import Foundation

// MARK: - Protocol

protocol BookSearchServiceProtocol: Sendable {
    func search(query: String) async throws -> [BookItem]
    func lookupISBN(_ isbn: String) async throws -> BookItem?
}

// MARK: - Implementation

actor BookSearchService: BookSearchServiceProtocol {
    private let openLibrary: OpenLibraryAPI
    private let googleBooks: GoogleBooksAPI
    private let requestTimeout: TimeInterval
    private let googleCircuit = CircuitBreaker(threshold: 3, cooldown: 60)
    private let openCircuit = CircuitBreaker(threshold: 3, cooldown: 60)
    
    init(
        openLibrary: OpenLibraryAPI = OpenLibraryAPI(),
        googleBooks: GoogleBooksAPI = GoogleBooksAPI(),
        timeout: TimeInterval = 10
    ) {
        self.openLibrary = openLibrary
        self.googleBooks = googleBooks
        self.requestTimeout = timeout
    }
    
    // MARK: - Search (Parallel)
    
    func search(query: String) async throws -> [BookItem] {
        // Run both APIs concurrently using Tasks, then collect via .result
        let googleTask = Task { try await self.fetchFromGoogle(query) }
        let openTask   = Task { try await self.fetchFromOpenLibrary(query) }

        let googleResult = await googleTask.result
        let openResult   = await openTask.result

        switch (googleResult, openResult) {
        case (.success(let g), .success(let o)):
            return mergeAndDedupe(primary: g, secondary: o)
        case (.success(let g), .failure):
            return g
        case (.failure, .success(let o)):
            return o
        case (.failure, .failure):
            throw AppError.allProvidersFailed
        }
    }
    
    // MARK: - ISBN Lookup (Sequential fallback, OL-first for richer data)
    
    func lookupISBN(_ isbn: String) async throws -> BookItem? {
        // Step 1: OL dedicated ISBN endpoint (richest data)
        if let book = try? await fetchWithTimeout({ try await self.openLibrary.searchByISBN(isbn: isbn) }) {
            return book
        }
        
        // Step 2: OL text search with ISBN string
        if let book = try? await fetchWithTimeout({ try await self.openLibrary.searchBooks(query: isbn) }).first {
            return book
        }
        
        // Step 3: Google Books
        if let book = try? await fetchWithTimeout({ try await self.googleBooks.searchBooks(query: isbn) }).first {
            return book
        }
        
        return nil
    }
    
    // MARK: - Private helpers
    
    private func fetchFromGoogle(_ query: String) async throws -> [BookItem] {
        guard await !googleCircuit.isOpen else {
            throw AppError.allProvidersFailed
        }
        do {
            let result = try await withTimeout(requestTimeout) {
                try await self.googleBooks.searchBooks(query: query)
            }
            await googleCircuit.recordSuccess()
            return result
        } catch {
            await googleCircuit.recordFailure()
            throw error
        }
    }
    
    private func fetchFromOpenLibrary(_ query: String) async throws -> [BookItem] {
        guard await !openCircuit.isOpen else {
            throw AppError.allProvidersFailed
        }
        do {
            let result = try await withTimeout(requestTimeout) {
                try await self.openLibrary.searchBooks(query: query)
            }
            await openCircuit.recordSuccess()
            return result
        } catch {
            await openCircuit.recordFailure()
            throw error
        }
    }
    
    private func fetchWithTimeout<T>(_ operation: @escaping @Sendable () async throws -> T) async throws -> T {
        try await withTimeout(requestTimeout, operation: operation)
    }
    
    /// Merges two result arrays, deduplicating by ISBN-13, then by normalized title.
    private func mergeAndDedupe(primary: [BookItem], secondary: [BookItem]) -> [BookItem] {
        var seenISBNs = Set<String>()
        var seenTitles = Set<String>()
        var merged = [BookItem]()
        
        func add(_ item: BookItem) {
            let titleKey = item.title.lowercased().trimmingCharacters(in: .whitespaces)
            if let isbn = item.isbn13, !isbn.isEmpty {
                guard seenISBNs.insert(isbn).inserted else { return }
                seenTitles.insert(titleKey)
            } else {
                guard seenTitles.insert(titleKey).inserted else { return }
            }
            merged.append(item)
        }
        
        primary.forEach(add)
        secondary.forEach(add)
        return merged
    }
}
