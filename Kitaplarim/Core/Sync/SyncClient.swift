//
//  SyncClient.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation

public enum SyncClientError: LocalizedError, Equatable, Sendable {
    case transport(URLError.Code, String)
    case http(statusCode: Int, bodySnippet: String)
    case decoding(details: String, codingPath: String)

    public var errorDescription: String? {
        switch self {
        case .transport(_, let message):
            return message
        case .http(let statusCode, _):
            return "HTTP \(statusCode)"
        case .decoding(let details, _):
            return details
        }
    }
}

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
        let request = try URLRequest.jsonPOST(url: syncURL, body: payload, timeout: 20.0)

        AppLog.sync.debug("Syncing \(payload.changes.count, privacy: .public) books...")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            if SyncErrorClassifier.transportCodes.contains(urlError.code) {
                throw SyncClientError.transport(urlError.code, urlError.localizedDescription)
            }
            throw urlError
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        guard httpResponse.statusCode == 200 else {
            let snippet = String(data: data.prefix(500), encoding: .utf8)
                ?? String(data: data.prefix(500), encoding: .isoLatin1)
                ?? ""
            throw SyncClientError.http(statusCode: httpResponse.statusCode, bodySnippet: snippet)
        }

        do {
            return try JSONCoders.iso8601Decoder.decode(SyncResponsePayload.self, from: data)
        } catch let decError as DecodingError {
            let (details, codingPath) = SyncErrorClassifier.describeDecodingError(decError)
            throw SyncClientError.decoding(details: details, codingPath: codingPath)
        }
    }

    public struct DeleteDeviceDataResponse: Decodable, Sendable, Equatable {
        public let deletedCount: Int
        public let serverTime: Date

        private enum CodingKeys: String, CodingKey {
            case deletedCount
            case serverTime
        }

        public init(deletedCount: Int, serverTime: Date) {
            self.deletedCount = deletedCount
            self.serverTime = serverTime
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.deletedCount = try container.decode(Int.self, forKey: .deletedCount)
            self.serverTime = try container.decodeIfPresent(Date.self, forKey: .serverTime) ?? Date()
        }
    }

    /// Permanently deletes all synced user_books for the given device on the server.
    public func deleteDeviceData(deviceId: String) async throws -> DeleteDeviceDataResponse {
        guard let encoded = deviceId.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "\(syncURL.absoluteString)/device/\(encoded)") else {
            throw AppError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.timeoutInterval = 15.0

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            if SyncErrorClassifier.transportCodes.contains(urlError.code) {
                throw SyncClientError.transport(urlError.code, urlError.localizedDescription)
            }
            throw urlError
        }

        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let snippet = String(data: data.prefix(500), encoding: .utf8) ?? ""
            throw SyncClientError.http(statusCode: status, bodySnippet: snippet)
        }

        return try JSONCoders.iso8601Decoder.decode(DeleteDeviceDataResponse.self, from: data)
    }

    // MARK: - Blob Sync (Book Cover, List Cover, Profile Photo)

    public func uploadBlob(kind: String, id: String, deviceId: String, jpegData: Data) async throws {
        guard let url = blobURL(kind: kind, id: id) else { throw AppError.invalidURL }
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.timeoutInterval = 20.0
        request.setValue(deviceId, forHTTPHeaderField: "X-Device-Id")
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        request.httpBody = jpegData

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let snippet = String(data: data.prefix(300), encoding: .utf8) ?? ""
            throw SyncClientError.http(statusCode: status, bodySnippet: snippet)
        }
    }

    public func downloadBlob(kind: String, id: String, deviceId: String) async throws -> Data? {
        guard let url = blobURL(kind: kind, id: id) else { throw AppError.invalidURL }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20.0
        request.setValue(deviceId, forHTTPHeaderField: "X-Device-Id")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AppError.requestFailed }
        if http.statusCode == 404 { return nil }
        guard (200...299).contains(http.statusCode) else {
            let snippet = String(data: data.prefix(300), encoding: .utf8) ?? ""
            throw SyncClientError.http(statusCode: http.statusCode, bodySnippet: snippet)
        }
        return data
    }

    public func deleteBlob(kind: String, id: String, deviceId: String) async throws {
        guard let url = blobURL(kind: kind, id: id) else { throw AppError.invalidURL }
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.timeoutInterval = 15.0
        request.setValue(deviceId, forHTTPHeaderField: "X-Device-Id")

        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) || http.statusCode == 404 else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            throw SyncClientError.http(statusCode: status, bodySnippet: "")
        }
    }

    private func blobURL(kind: String, id: String) -> URL? {
        guard let encKind = kind.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let encId = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else {
            return nil
        }
        return URL(string: "\(syncURL.absoluteString)/blobs/\(encKind)/\(encId)")
    }

    /// Checks if the backend server responds to /health with HTTP 200..299
    public func checkHealth(timeout: TimeInterval = 5.0) async -> Bool {
        var request = URLRequest(url: healthURL)
        request.httpMethod = "GET"
        request.timeoutInterval = timeout
        let startedAt = ContinuousClock.now

        do {
            let (_, response) = try await session.data(for: request)
            let elapsedMs = Int(startedAt.duration(to: .now) / .milliseconds(1))
            if let http = response as? HTTPURLResponse {
                if (200...299).contains(http.statusCode) {
                    return true
                }
                AppLog.network.warning("Health check returned HTTP \(http.statusCode, privacy: .public) in \(elapsedMs, privacy: .public) ms")
                await DiagnosticsService.shared.recordReport(
                    type: "Sunucu Sağlık Kontrolü",
                    summary: "HTTP \(http.statusCode) (\(elapsedMs) ms)",
                    details: [
                        "url": healthURL.absoluteString,
                        "statusCode": "\(http.statusCode)",
                        "durationMs": "\(elapsedMs)"
                    ]
                )
            }
            return false
        } catch {
            let elapsedMs = Int(startedAt.duration(to: .now) / .milliseconds(1))
            let urlError = error as? URLError
            if urlError?.code == .cancelled || error is CancellationError {
                return false
            }
            let codeDesc = urlError.map { "\($0.code.rawValue) (\($0.code))" } ?? String(describing: type(of: error))
            AppLog.network.warning("Health check failed (\(codeDesc, privacy: .public)) in \(elapsedMs, privacy: .public) ms: \(error.localizedDescription, privacy: .public)")
            await DiagnosticsService.shared.recordReport(
                type: "Sunucu Sağlık Kontrolü",
                summary: "Bağlantı hatası: \(codeDesc) (\(elapsedMs) ms)",
                details: [
                    "url": healthURL.absoluteString,
                    "errorCode": codeDesc,
                    "durationMs": "\(elapsedMs)",
                    "description": error.localizedDescription
                ]
            )
            return false
        }
    }
}
