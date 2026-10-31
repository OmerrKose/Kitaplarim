//
//  NetworkHelpers.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import Foundation

// MARK: - Timeout

/// Runs an async operation with a timeout. Throws AppError.timedOut if exceeded.
func withTimeout<T: Sendable>(
    _ seconds: TimeInterval,
    operation: @escaping @Sendable () async throws -> T
) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await operation() }
        group.addTask {
            try await Task.sleep(for: .seconds(seconds))
            throw AppError.timedOut
        }
        guard let result = try await group.next() else {
            throw AppError.timedOut
        }
        group.cancelAll()
        return result
    }
}

// MARK: - Retry

/// Retries an async throwing operation up to maxAttempts times on retryable errors.
func withRetry<T: Sendable>(
    maxAttempts: Int = 2,
    delay: TimeInterval = 0.5,
    retryableError: @escaping @Sendable (Error) -> Bool = { error in
        if let appError = error as? AppError {
            switch appError {
            case .timedOut, .requestFailed: return true
            case .httpError(let code): return (500...599).contains(code)
            default: return false
            }
        }
        if let urlError = error as? URLError {
            return urlError.code == .timedOut || urlError.code == .networkConnectionLost
        }
        return false
    },
    operation: @escaping @Sendable () async throws -> T
) async throws -> T {
    var lastError: Error = AppError.requestFailed
    for attempt in 0..<maxAttempts {
        do {
            return try await operation()
        } catch {
            lastError = error
            guard retryableError(error), attempt < maxAttempts - 1 else { break }
            try? await Task.sleep(for: .seconds(delay))
        }
    }
    throw lastError
}

// MARK: - Circuit Breaker

/// Tracks API failure counts and opens a circuit after threshold failures.
/// When open, calls are rejected immediately for cooldown duration.
actor CircuitBreaker {
    private var failureCount = 0
    private var lastFailureTime: Date?
    private let threshold: Int
    private let cooldown: TimeInterval
    
    init(threshold: Int = 3, cooldown: TimeInterval = 60) {
        self.threshold = threshold
        self.cooldown = cooldown
    }
    
    var isOpen: Bool {
        guard failureCount >= threshold, let last = lastFailureTime else { return false }
        return Date().timeIntervalSince(last) < cooldown
    }
    
    func recordFailure() {
        failureCount += 1
        lastFailureTime = Date()
    }
    
    func recordSuccess() {
        failureCount = 0
        lastFailureTime = nil
    }
    
    func reset() {
        failureCount = 0
        lastFailureTime = nil
    }
}
