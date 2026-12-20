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
    private let backendCircuit = CircuitBreaker(threshold: 3, cooldown: 15)
    
    // In-memory query cache with 5-minute TTL keyed by (query, offset)
    private struct CacheKey: Hashable {
        let query: String
        let offset: Int
    }
    private var queryCache: [CacheKey: (results: [BookItem], timestamp: Date)] = [:]
    private let cacheTTL: TimeInterval = 300
    
    init(backend: BackendBookAPI = BackendBookAPI()) {
        self.backend = backend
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

        let backendResults = try await guarded(timeout: 4) {
            try await self.backend.searchBooks(query: query, limit: limit, offset: offset)
        } onFailure: { error in
            AppLog.network.error("Backend query failed for '\(query)' (offset: \(offset, privacy: .public)): \(error.localizedDescription, privacy: .public)")
        }
        cache(results: backendResults, for: cacheKey)
        return backendResults
    }

    func lookupISBN(_ isbn: String) async throws -> BookItem? {
        try await guarded(timeout: 5) {
            try await self.backend.searchByISBN(isbn: isbn)
        } onFailure: { error in
            AppLog.network.error("Backend ISBN lookup failed for '\(isbn, privacy: .private)': \(error.localizedDescription, privacy: .public)")
        }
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

    /// Runs a backend call behind the circuit breaker and timeout, mapping failures to `AppError`.
    private func guarded<T: Sendable>(
        timeout: TimeInterval,
        _ operation: @escaping @Sendable () async throws -> T,
        onFailure: (Error) -> Void
    ) async throws -> T {
        guard await !backendCircuit.isOpen else { throw AppError.serverUnreachable }
        do {
            let result = try await withTimeout(timeout, operation: operation)
            await backendCircuit.recordSuccess()
            return result
        } catch {
            if error is CancellationError || (error as? URLError)?.code == .cancelled {
                throw CancellationError()
            }
            await backendCircuit.recordFailure()
            onFailure(error)
            throw AppError.from(error)
        }
    }
}
