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

    /// Actively checks whether the backend /health endpoint returns HTTP 200..299
    public func checkHealth(timeout: TimeInterval = 3.0) async throws -> Bool {
        var request = URLRequest(url: Self.healthURL)
        request.httpMethod = "GET"
        request.timeoutInterval = timeout
        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { return false }
        return (200...299).contains(http.statusCode)
    }

    /// Searches your local PostgreSQL database catalog with trigram fuzzy matching.
    /// On cache miss, the backend fetches from Open Library, stores it, and returns it.
    func searchBooks(query: String, limit: Int = 20, offset: Int = 0) async throws -> [BookItem] {
        guard var components = URLComponents(url: baseURL.appendingPathComponent("search"), resolvingAgainstBaseURL: true) else {
            throw APIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset))
        ]
        guard let url = components.url else { throw APIError.invalidURL }

        AppLog.network.debug("Requesting: \(url.absoluteString, privacy: .public)")

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        guard httpResponse.statusCode == 200 else {
            AppLog.network.error("HTTP Error: \(httpResponse.statusCode, privacy: .public) for \(url.absoluteString, privacy: .public)")
            throw APIError.httpError(httpResponse.statusCode)
        }

        let items = try JSONDecoder().decode([BookItem].self, from: data)
        AppLog.network.debug("Received \(items.count, privacy: .public) books from backend")
        return items
    }

    /// Looks up a book by ISBN from your local database catalog.
    /// On cache miss, the backend fetches from Open Library, stores it, and returns it.
    func searchByISBN(isbn: String) async throws -> BookItem? {
        let cleanIsbn = isbn.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "-", with: "")

        let url = baseURL.appendingPathComponent("isbn").appendingPathComponent(cleanIsbn)

        AppLog.network.debug("Looking up ISBN: \(url.absoluteString, privacy: .public)")

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        if httpResponse.statusCode == 404 {
            AppLog.network.info("ISBN \(cleanIsbn, privacy: .public) not found (404)")
            return nil
        }

        guard httpResponse.statusCode == 200 else {
            AppLog.network.error("HTTP Error: \(httpResponse.statusCode, privacy: .public) for ISBN \(cleanIsbn, privacy: .public)")
            throw APIError.httpError(httpResponse.statusCode)
        }

        let item = try JSONDecoder().decode(BookItem.self, from: data)
        AppLog.network.debug("Found book for ISBN \(cleanIsbn, privacy: .public): \(item.title)")
        return item
    }

    /// Normalizes a list of raw genre/category strings to Turkish catalog genres.
    /// Returns a dictionary mapping each raw string to its normalized Turkish title (or nil if invalid/blacklisted).
    func normalizeGenres(_ genres: [String]) async throws -> [String: String?] {
        guard !genres.isEmpty else { return [:] }

        let url = Self.genresNormalizeURL

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10

        let bodyPayload = ["genres": genres]
        request.httpBody = try JSONSerialization.data(withJSONObject: bodyPayload)

        AppLog.network.debug("Normalizing \(genres.count, privacy: .public) genres via \(url.absoluteString, privacy: .public)")

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        guard httpResponse.statusCode == 200 else {
            AppLog.network.error("HTTP Error: \(httpResponse.statusCode, privacy: .public) for normalize")
            throw APIError.httpError(httpResponse.statusCode)
        }

        let result = try JSONDecoder().decode([String: String?].self, from: data)
        AppLog.network.debug("Successfully normalized \(result.count, privacy: .public) genres")
        return result
    }

    /// Sends CSV file content and compact existing book list to backend for preview and deduplication.
    func previewCSVImport(csv: String, existing: [CSVImportExistingBookDto]) async throws -> CSVImportPreviewResponse {
        var request = URLRequest(url: Self.csvImportPreviewURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        struct Payload: Encodable {
            let csv: String
            let existing: [CSVImportExistingBookDto]
        }
        let encoder = JSONEncoder()
        request.httpBody = try encoder.encode(Payload(csv: csv, existing: existing))

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }
        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(CSVImportPreviewResponse.self, from: data)
    }

    /// Batches title refresh lookups against the backend catalog in chunks of up to 500.
    func batchRefreshTitles(items: [TitleRefreshItem]) async throws -> [TitleRefreshResult] {
        guard !items.isEmpty else { return [] }

        var request = URLRequest(url: Self.titlesRefreshURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15

        struct Payload: Encodable {
            let items: [TitleRefreshItem]
        }
        let encoder = JSONEncoder()
        request.httpBody = try encoder.encode(Payload(items: items))

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }
        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }

        let result = try JSONDecoder().decode(TitleRefreshResponse.self, from: data)
        return result.updated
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

    init(id: String, isbn13: String?, title: String) {
        self.id = id
        self.isbn13 = isbn13
        self.title = title
    }
}

nonisolated struct TitleRefreshResult: Codable, Sendable {
    let id: String
    let title: String
}

nonisolated struct TitleRefreshResponse: Codable, Sendable {
    let updated: [TitleRefreshResult]
}
