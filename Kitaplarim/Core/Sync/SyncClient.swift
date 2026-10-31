//
//  SyncClient.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation

nonisolated public struct SyncClient: Sendable {
    private let session: URLSession
    private let syncURL: URL
    private let healthURL: URL

    nonisolated public init(
        session: URLSession = BackendBookAPI.sharedSession,
        syncURL: URL = BackendBookAPI.syncURL,
        healthURL: URL = BackendBookAPI.healthURL
    ) {
        self.session = session
        self.syncURL = syncURL
        self.healthURL = healthURL
    }

    /// Performs HTTP POST /api/v1/sync sending local changes and receiving remote server changes.
    public func sync(payload: SyncRequestPayload) async throws -> SyncResponsePayload {
        var request = URLRequest(url: syncURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10.0

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(payload)

        AppLog.sync.debug("Syncing \(payload.changes.count, privacy: .public) books to \(syncURL.absoluteString, privacy: .public)...")

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        guard httpResponse.statusCode == 200 else {
            throw AppError.httpError(httpResponse.statusCode)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(SyncResponsePayload.self, from: data)
    }

    /// Checks if the backend server responds to /health with HTTP 200..299
    public func checkHealth(timeout: TimeInterval = 3.0) async -> Bool {
        var request = URLRequest(url: healthURL)
        request.httpMethod = "GET"
        request.timeoutInterval = timeout

        do {
            let (_, response) = try await session.data(for: request)
            if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                return true
            }
            return false
        } catch {
            return false
        }
    }
}
