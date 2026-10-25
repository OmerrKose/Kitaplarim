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
    private let requestTimeout: TimeInterval
    private let backendCircuit = CircuitBreaker(threshold: 3, cooldown: 15)
    
    // In-memory query cache with 5-minute TTL
    private var queryCache: [String: (results: [BookItem], timestamp: Date)] = [:]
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
    
    func search(query: String) async throws -> [BookItem] {
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let cached = queryCache[key], Date().timeIntervalSince(cached.timestamp) < cacheTTL {
            return cached.results
        }

        if await !backendCircuit.isOpen {
            do {
                let backendResults = try await withTimeout(4, operation: { try await self.backend.searchBooks(query: query) })
                await backendCircuit.recordSuccess()
                cache(results: backendResults, for: key)
                return backendResults
            } catch {
                if error is CancellationError || (error as? URLError)?.code == .cancelled {
                    throw CancellationError()
                }
                await backendCircuit.recordFailure()
                #if DEBUG
                print("⚠️ [BookSearchService] Backend query failed for '\(query)': \(error)")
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

    private func cache(results: [BookItem], for key: String) {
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
