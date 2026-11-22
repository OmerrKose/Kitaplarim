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

// MARK: - JSON POST

nonisolated extension URLRequest {
    /// Builds a POST request with a JSON-encoded body and the given timeout.
    static func jsonPOST<Body: Encodable>(
        url: URL,
        body: Body,
        timeout: TimeInterval
    ) throws -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = timeout
        request.httpBody = try JSONCoders.iso8601Encoder.encode(body)
        return request
    }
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
