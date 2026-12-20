//
//  BackendBookAPI.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.09.2026.
//

import Foundation

public struct BackendBookAPI: Sendable {
    private let baseURL: URL
    private let session: URLSession

    nonisolated public static let sharedSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        return URLSession(configuration: config)
    }()

    nonisolated private static var serverHostAndPort: (scheme: String, hostPort: String) {
        let input: String
        if let customHost = UserDefaults.standard.string(forKey: "backend_host"), !customHost.isEmpty {
            input = customHost
        } else if let plistHost = Bundle.main.object(forInfoDictionaryKey: "BACKEND_HOST") as? String, !plistHost.isEmpty {
            input = plistHost
        } else {
            input = "192.168.1.200"
        }
        var cleaned = input.trimmingCharacters(in: .whitespacesAndNewlines)
        var scheme = "http"
        if cleaned.hasPrefix("https://") {
            scheme = "https"
            cleaned = String(cleaned.dropFirst(8))
        } else if cleaned.hasPrefix("http://") {
            scheme = "http"
            cleaned = String(cleaned.dropFirst(7))
        }
        cleaned = cleaned.components(separatedBy: "/").first ?? cleaned
        let hostPort: String
        if cleaned.contains(":") {
            hostPort = cleaned
        } else {
            hostPort = "\(cleaned):5050"
        }
        return (scheme, hostPort)
    }

    nonisolated public static var serverRootURL: URL {
        let (scheme, hostPort) = serverHostAndPort
        return URL(string: "\(scheme)://\(hostPort)")!
    }

    nonisolated public static var apiBaseURL: URL {
        serverRootURL.appendingPathComponent("api").appendingPathComponent("v1")
    }

    nonisolated public static var healthURL: URL {
        serverRootURL.appendingPathComponent("health")
    }

    nonisolated public static var syncURL: URL {
        apiBaseURL.appendingPathComponent("sync")
    }

    nonisolated public static var genresNormalizeURL: URL {
        apiBaseURL.appendingPathComponent("genres").appendingPathComponent("normalize")
    }

    nonisolated public static var csvImportPreviewURL: URL {
        apiBaseURL.appendingPathComponent("imports").appendingPathComponent("csv").appendingPathComponent("preview")
    }

    nonisolated public static var titlesRefreshURL: URL {
        defaultBaseURL.appendingPathComponent("titles").appendingPathComponent("refresh")
    }

    nonisolated public static var defaultBaseURL: URL {
        apiBaseURL.appendingPathComponent("books")
    }

    nonisolated public init(
        baseURL: URL = BackendBookAPI.defaultBaseURL,
        session: URLSession = BackendBookAPI.sharedSession
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    /// Searches your local PostgreSQL database catalog with trigram fuzzy matching.
    /// On cache miss, the backend fetches from Open Library, stores it, and returns it.
    func searchBooks(query: String, limit: Int = 20, offset: Int = 0) async throws -> [BookItem] {
        guard var components = URLComponents(url: baseURL.appendingPathComponent("search"), resolvingAgainstBaseURL: true) else {
            throw AppError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset))
        ]
        guard let url = components.url else { throw AppError.invalidURL }

        AppLog.network.debug("Requesting search: \(url.absoluteString, privacy: .private)")

        let items = try await decodedResponse([BookItem].self, from: session.data(from: url), context: url.absoluteString)
        AppLog.network.debug("Received \(items.count, privacy: .public) books from backend")
        return items
    }

    /// Looks up a book by ISBN from your local database catalog.
    /// On cache miss, the backend fetches from Open Library, stores it, and returns it.
    func searchByISBN(isbn: String) async throws -> BookItem? {
        guard let cleanIsbn = ISBN.clean(isbn) else {
            return nil
        }

        let url = baseURL.appendingPathComponent("isbn").appendingPathComponent(cleanIsbn)

        AppLog.network.debug("Looking up ISBN: \(url.absoluteString, privacy: .private)")

        let (data, response) = try await session.data(from: url)
        if (response as? HTTPURLResponse)?.statusCode == 404 {
            AppLog.network.info("ISBN \(cleanIsbn, privacy: .private) not found (404)")
            return nil
        }

        let item = try decodedResponse(BookItem.self, from: (data, response), context: "ISBN lookup")
        AppLog.network.debug("Found book for ISBN \(cleanIsbn, privacy: .private): \(item.title, privacy: .private)")
        return item
    }

    /// Normalizes a list of raw genre/category strings to Turkish catalog genres.
    /// Returns a dictionary mapping each raw string to its normalized Turkish title (or nil if invalid/blacklisted).
    func normalizeGenres(_ genres: [String]) async throws -> [String: String?] {
        guard !genres.isEmpty else { return [:] }

        struct Payload: Encodable {
            let genres: [String]
        }
        let url = Self.genresNormalizeURL
        let request = try URLRequest.jsonPOST(url: url, body: Payload(genres: genres), timeout: 10)

        AppLog.network.debug("Normalizing \(genres.count, privacy: .public) genres via \(url.absoluteString, privacy: .private)")

        let result = try await post(request, as: [String: String?].self, context: "normalize")
        AppLog.network.debug("Successfully normalized \(result.count, privacy: .public) genres")
        return result
    }

    /// Sends CSV file content and compact existing book list to backend for preview and deduplication.
    func previewCSVImport(csv: String, existing: [CSVImportExistingBookDto]) async throws -> CSVImportPreviewResponse {
        struct Payload: Encodable {
            let csv: String
            let existing: [CSVImportExistingBookDto]
        }
        let request = try URLRequest.jsonPOST(url: Self.csvImportPreviewURL, body: Payload(csv: csv, existing: existing), timeout: 30)
        return try await post(request, as: CSVImportPreviewResponse.self, context: "CSV import preview")
    }

    /// Batches title refresh lookups against the backend catalog in chunks of up to 500.
    func batchRefreshTitles(items: [TitleRefreshItem]) async throws -> [TitleRefreshResult] {
        guard !items.isEmpty else { return [] }

        struct Payload: Encodable {
            let items: [TitleRefreshItem]
        }
        let request = try URLRequest.jsonPOST(url: Self.titlesRefreshURL, body: Payload(items: items), timeout: 15)
        return try await post(request, as: TitleRefreshResponse.self, context: "title refresh").updated
    }

    // MARK: - Private helpers

    private func post<T: Decodable>(_ request: URLRequest, as type: T.Type, context: String) async throws -> T {
        try await decodedResponse(type, from: session.data(for: request), context: context)
    }

    /// Requires an HTTP 200 response, then decodes its body; `context` only labels the error log.
    private func decodedResponse<T: Decodable>(_ type: T.Type, from result: (Data, URLResponse), context: String) throws -> T {
        let (data, response) = result
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }
        guard httpResponse.statusCode == 200 else {
            let error = Self.mapHTTPError(statusCode: httpResponse.statusCode, data: data)
            AppLog.network.error("HTTP Error: \(httpResponse.statusCode, privacy: .public) for \(context, privacy: .public) — \(error.errorDescription ?? "no detail", privacy: .public)")
            throw error
        }
        return try JSONCoders.iso8601Decoder.decode(type, from: data)
    }

    private nonisolated struct ProblemDetailsPayload: Decodable {
        let detail: String?
        let title: String?
        let error: String?
    }

    nonisolated static func mapHTTPError(statusCode: Int, data: Data) -> AppError {
        if let message = extractProblemDetail(from: data), !message.isEmpty {
            return .serverError(statusCode: statusCode, message: message)
        }
        return .httpError(statusCode)
    }

    nonisolated static func extractProblemDetail(from data: Data) -> String? {
        guard !data.isEmpty,
              let payload = try? JSONDecoder().decode(ProblemDetailsPayload.self, from: data) else {
            return nil
        }
        for candidate in [payload.detail, payload.error, payload.title] {
            if let text = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                return text
            }
        }
        return nil
    }
}

nonisolated struct CSVImportExistingBookDto: Codable, Sendable {
    let isbn13: String?
    let title: String
    let authors: [String]

    init(isbn13: String?, title: String, authors: [String]) {
        self.isbn13 = isbn13
        self.title = title
        self.authors = authors
    }
}

nonisolated struct CSVImportPreviewResponse: Codable, Sendable {
    let newBooks: [CSVImportedBookDto]
    let duplicateCount: Int
    let invalidRows: [CSVImportInvalidRowDto]

    var newCount: Int { newBooks.count }
    var existingCount: Int { duplicateCount }
    var invalidCount: Int { invalidRows.count }
    var totalRows: Int { newBooks.count + duplicateCount + invalidRows.count }
}

nonisolated struct CSVImportedBookDto: Codable, Sendable, Identifiable {
    nonisolated var id: String {
        if let isbn = isbn13, !isbn.isEmpty { return isbn }
        return "\(title)|\(authors.first ?? "")"
    }
    let title: String
    let authors: [String]
    let isbn13: String?
    let pageCount: Int?
    let publisher: String?
    let publishedYear: String?
    let status: ReadingStatus
    let rating: Int?
    let dateRead: Date?
    let dateAdded: Date?
    let notes: String?
    let coverUrl: String?
    let thumbnailURL: String?
    let genre: String?

    nonisolated var effectiveCoverURL: URL? {
        if let urlStr = coverUrl ?? thumbnailURL, let url = URL(string: urlStr) {
            return url
        }
        return nil
    }
}

nonisolated struct CSVImportInvalidRowDto: Codable, Sendable, Identifiable {
    nonisolated var id: Int { row }
    let row: Int
    let reason: String
}

nonisolated struct TitleRefreshItem: Codable, Sendable {
    let id: String
    let isbn13: String?
    let title: String
    let publisher: String?

    init(id: String, isbn13: String?, title: String, publisher: String? = nil) {
        self.id = id
        self.isbn13 = isbn13
        self.title = title
        self.publisher = publisher
    }
}

nonisolated struct TitleRefreshResult: Codable, Sendable {
    let id: String
    let title: String
    let publisher: String?
}

nonisolated struct TitleRefreshResponse: Codable, Sendable {
    let updated: [TitleRefreshResult]
}
