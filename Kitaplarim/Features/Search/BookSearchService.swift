//
//  BookSearchService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import Foundation

// MARK: - Protocol

protocol BookSearchServiceProtocol: Sendable {
    func search(query: String, limit: Int, offset: Int) async throws -> [BookItem]
    func lookupISBN(_ isbn: String) async throws -> BookItem?
    func resetCircuits() async
}

extension BookSearchServiceProtocol {
    func search(query: String) async throws -> [BookItem] {
        try await search(query: query, limit: 20, offset: 0)
    }
}

// MARK: - Implementation

actor BookSearchService: BookSearchServiceProtocol {
    private let backend: BackendBookAPI
    private let requestTimeout: TimeInterval
    private let backendCircuit = CircuitBreaker(threshold: 3, cooldown: 15)
    
    // In-memory query cache with 5-minute TTL keyed by (query, offset)
    private struct CacheKey: Hashable {
        let query: String
        let offset: Int
    }
    private var queryCache: [CacheKey: (results: [BookItem], timestamp: Date)] = [:]
    private let cacheTTL: TimeInterval = 300
    
    init(
        backend: BackendBookAPI = BackendBookAPI(),
        timeout: TimeInterval = 12
    ) {
        self.backend = backend
        self.requestTimeout = timeout
    }
    
    func resetCircuits() async {
        await backendCircuit.reset()
        queryCache.removeAll()
    }
    // MARK: - Search (Parallel with Robust Fallback & Fast Cache)
    
    func search(query: String, limit: Int = 20, offset: Int = 0) async throws -> [BookItem] {
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let cacheKey = CacheKey(query: key, offset: offset)
        if let cached = queryCache[cacheKey], Date().timeIntervalSince(cached.timestamp) < cacheTTL {
            return cached.results
        }

        if await !backendCircuit.isOpen {
            do {
                let backendResults = try await withTimeout(4, operation: {
                    try await self.backend.searchBooks(query: query, limit: limit, offset: offset)
                })
                await backendCircuit.recordSuccess()
                cache(results: backendResults, for: cacheKey)
                return backendResults
            } catch {
                if error is CancellationError || (error as? URLError)?.code == .cancelled {
                    throw CancellationError()
                }
                await backendCircuit.recordFailure()
                #if DEBUG
                print("⚠️ [BookSearchService] Backend query failed for '\(query)' (offset: \(offset)): \(error)")
                #endif
                throw AppError.from(error)
            }
        }
        throw AppError.serverUnreachable
    }

    func lookupISBN(_ isbn: String) async throws -> BookItem? {
        if await !backendCircuit.isOpen {
            do {
                let book = try await withTimeout(5, operation: { try await self.backend.searchByISBN(isbn: isbn) })
                await backendCircuit.recordSuccess()
                return book
            } catch {
                if error is CancellationError || (error as? URLError)?.code == .cancelled {
                    throw CancellationError()
                }
                await backendCircuit.recordFailure()
                #if DEBUG
                print("⚠️ [BookSearchService] Backend ISBN lookup failed for '\(isbn)': \(error)")
                #endif
                throw AppError.from(error)
            }
        }
        throw AppError.serverUnreachable
    }

    private func cache(results: [BookItem], for key: CacheKey) {
        let now = Date()
        // First, clear expired entries
        for (k, v) in queryCache {
            if now.timeIntervalSince(v.timestamp) >= cacheTTL {
                queryCache.removeValue(forKey: k)
            }
        }
        
        // If still too large, remove the oldest entry
        if queryCache.count >= 50 {
            if let oldestKey = queryCache.min(by: { $0.value.timestamp < $1.value.timestamp })?.key {
                queryCache.removeValue(forKey: oldestKey)
            }
        }
        
        queryCache[key] = (results: results, timestamp: now)
    }
    
    // MARK: - Private helpers
    
    private func fetchWithTimeout<T>(_ operation: @escaping @Sendable () async throws -> T) async throws -> T {
        try await withTimeout(requestTimeout, operation: operation)
    }
}
