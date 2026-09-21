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
    func resetCircuits() async
}

// MARK: - Implementation

actor BookSearchService: BookSearchServiceProtocol {
    private let backend: BackendBookAPI
    private let openLibrary: OpenLibraryAPI
    private let googleBooks: GoogleBooksAPI
    private let requestTimeout: TimeInterval
    private let backendCircuit = CircuitBreaker(threshold: 3, cooldown: 15)
    private let googleCircuit = CircuitBreaker(threshold: 3, cooldown: 15)
    private let openCircuit = CircuitBreaker(threshold: 3, cooldown: 15)
    private let allowExternalFallback = false
    
    // In-memory query cache with 5-minute TTL
    private var queryCache: [String: (results: [BookItem], timestamp: Date)] = [:]
    private let cacheTTL: TimeInterval = 300
    
    init(
        backend: BackendBookAPI = BackendBookAPI(),
        openLibrary: OpenLibraryAPI = OpenLibraryAPI(),
        googleBooks: GoogleBooksAPI = GoogleBooksAPI(),
        timeout: TimeInterval = 12
    ) {
        self.backend = backend
        self.openLibrary = openLibrary
        self.googleBooks = googleBooks
        self.requestTimeout = timeout
    }
    
    func resetCircuits() async {
        await backendCircuit.reset()
        await googleCircuit.reset()
        await openCircuit.reset()
        queryCache.removeAll()
    }
    // MARK: - Search (Parallel with Robust Fallback & Fast Cache)
    
    func search(query: String) async throws -> [BookItem] {
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let cached = queryCache[key], Date().timeIntervalSince(cached.timestamp) < cacheTTL {
            return cached.results
        }

        // Step 1: Query your own backend catalog first (<70ms cache hit or server-side fetch)
        if await !backendCircuit.isOpen {
            do {
                let backendResults = try await withTimeout(4, operation: { try await self.backend.searchBooks(query: query) })
                if !backendResults.isEmpty {
                    await backendCircuit.recordSuccess()
                    cache(results: backendResults, for: key)
                    return backendResults
                }
            } catch {
                #if DEBUG
                print("⚠️ [BookSearchService] Backend query failed for '\(query)': \(error). Falling back to Google/OpenLibrary.")
                #endif
            }
        }

        guard allowExternalFallback else {
            cache(results: [], for: key)
            return []
        }

        // Step 2: Direct fallback to client-side external APIs if backend is offline/unreachable
        async let googleFetch = fetchFromGoogleSafe(query)
        async let openFetch = fetchFromOpenLibrarySafe(query)

        let (gResults, oResults) = await (googleFetch, openFetch)

        let finalResults: [BookItem]
        if let g = gResults, let o = oResults {
            finalResults = mergeAndDedupe(primary: g, secondary: o)
        } else if let g = gResults {
            finalResults = g
        } else if let o = oResults {
            finalResults = o
        } else {
            throw AppError.allProvidersFailed
        }
        cache(results: finalResults, for: key)
        return finalResults
    }
    
    // MARK: - ISBN Lookup (Sequential fallback, OL-first for richer data)
    
    func lookupISBN(_ isbn: String) async throws -> BookItem? {
        // Step 1: Query your own backend catalog first (instant DB hit or backend caches from Open Library)
        if await !backendCircuit.isOpen {
            do {
                if let book = try await withTimeout(5, operation: { try await self.backend.searchByISBN(isbn: isbn) }) {
                    await backendCircuit.recordSuccess()
                    return book
                }
            } catch {
                #if DEBUG
                print("⚠️ [BookSearchService] Backend ISBN lookup failed for '\(isbn)': \(error). Falling back.")
                #endif
            }
        }

        guard allowExternalFallback else {
            return nil
        }

        // Step 2: Direct fallback to OL dedicated ISBN endpoint (offline fallback)
        if let book = try? await fetchWithTimeout({ try await self.openLibrary.searchByISBN(isbn: isbn) }) {
            return book
        }
        
        // Step 3: Direct fallback to OL text search with ISBN string
        if let book = try? await fetchWithTimeout({ try await self.openLibrary.searchBooks(query: isbn) }).first {
            return book
        }
        
        // Step 4: Direct fallback to Google Books
        if let book = try? await fetchWithTimeout({ try await self.googleBooks.searchBooks(query: isbn) }).first {
            return book
        }
        
        return nil
    }

    private func cache(results: [BookItem], for key: String) {
        if queryCache.count > 50 {
            queryCache.removeAll()
        }
        queryCache[key] = (results: results, timestamp: Date())
    }
    
    // MARK: - Private helpers
    
    private func fetchFromGoogleSafe(_ query: String) async -> [BookItem]? {
        do {
            return try await fetchFromGoogle(query)
        } catch {
            return nil
        }
    }

    private func fetchFromOpenLibrarySafe(_ query: String) async -> [BookItem]? {
        do {
            return try await fetchFromOpenLibrary(query)
        } catch {
            return nil
        }
    }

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
        } catch is CancellationError {
            throw CancellationError()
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
        } catch is CancellationError {
            throw CancellationError()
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
