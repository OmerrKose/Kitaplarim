//
//  BackendBookAPI.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.09.2026.
//

import Foundation

struct BackendBookAPI: Sendable {
    private let baseURL: URL
    private let session: URLSession

    nonisolated static var defaultBaseURL: URL {
        // 1. User override (Settings → Backend Host)
        if let customHost = UserDefaults.standard.string(forKey: "backend_host"), !customHost.isEmpty {
            return sanitizeBaseURL(from: customHost)
        }
        // 2. Info.plist / xcconfig value (set BACKEND_HOST in build settings per scheme)
        if let plistHost = Bundle.main.object(forInfoDictionaryKey: "BACKEND_HOST") as? String, !plistHost.isEmpty {
            return URL(string: "http://\(plistHost):5050/api/v1/books")!
        }
        // 3. Dedicated MacBook Air server (simulator and device alike)
        return URL(string: "http://192.168.1.200:5050/api/v1/books")!
    }

    nonisolated private static func sanitizeBaseURL(from input: String) -> URL {
        var cleaned = input.trimmingCharacters(in: .whitespacesAndNewlines)
        var scheme = "http"
        if cleaned.hasPrefix("https://") {
            scheme = "https"
            cleaned = String(cleaned.dropFirst(8))
        } else if cleaned.hasPrefix("http://") {
            cleaned = String(cleaned.dropFirst(7))
        }
        // Strip trailing slashes or subpaths
        cleaned = cleaned.components(separatedBy: "/").first ?? cleaned
        // Strip port if already provided by user, otherwise append 5050
        let hostPort: String
        if cleaned.contains(":") {
            hostPort = cleaned
        } else {
            hostPort = "\(cleaned):5050"
        }
        return URL(string: "\(scheme)://\(hostPort)/api/v1/books") ?? URL(string: "http://192.168.1.200:5050/api/v1/books")!
    }

    nonisolated init(
        baseURL: URL = BackendBookAPI.defaultBaseURL,
        session: URLSession = URLSession.shared
    ) {
        self.baseURL = baseURL
        self.session = session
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

        #if DEBUG
        print("🌐 [BackendBookAPI] Requesting: \(url.absoluteString)")
        #endif

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        guard httpResponse.statusCode == 200 else {
            #if DEBUG
            print("⚠️ [BackendBookAPI] HTTP Error: \(httpResponse.statusCode) for \(url)")
            #endif
            throw APIError.httpError(httpResponse.statusCode)
        }

        let items = try JSONDecoder().decode([BookItem].self, from: data)
        #if DEBUG
        print("✅ [BackendBookAPI] Received \(items.count) books from backend")
        #endif
        return items
    }

    /// Looks up a book by ISBN from your local database catalog.
    /// On cache miss, the backend fetches from Open Library, stores it, and returns it.
    func searchByISBN(isbn: String) async throws -> BookItem? {
        let cleanIsbn = isbn.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "-", with: "")

        let url = baseURL.appendingPathComponent("isbn").appendingPathComponent(cleanIsbn)

        #if DEBUG
        print("🌐 [BackendBookAPI] Looking up ISBN: \(url.absoluteString)")
        #endif

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        if httpResponse.statusCode == 404 {
            #if DEBUG
            print("ℹ️ [BackendBookAPI] ISBN \(cleanIsbn) not found (404)")
            #endif
            return nil
        }

        guard httpResponse.statusCode == 200 else {
            #if DEBUG
            print("⚠️ [BackendBookAPI] HTTP Error: \(httpResponse.statusCode) for ISBN \(cleanIsbn)")
            #endif
            throw APIError.httpError(httpResponse.statusCode)
        }

        let item = try JSONDecoder().decode(BookItem.self, from: data)
        #if DEBUG
        print("✅ [BackendBookAPI] Found book for ISBN \(cleanIsbn): \(item.title)")
        #endif
        return item
    }

    /// Normalizes a list of raw genre/category strings to Turkish catalog genres.
    /// Returns a dictionary mapping each raw string to its normalized Turkish title (or nil if invalid/blacklisted).
    func normalizeGenres(_ genres: [String]) async throws -> [String: String?] {
        guard !genres.isEmpty else { return [:] }

        var apiBase = baseURL
        apiBase.deleteLastPathComponent() // removes /books -> /api/v1
        let url = apiBase.appendingPathComponent("genres").appendingPathComponent("normalize")

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10

        let bodyPayload = ["genres": genres]
        request.httpBody = try JSONSerialization.data(withJSONObject: bodyPayload)

        #if DEBUG
        print("🌐 [BackendBookAPI] Normalizing \(genres.count) genres via \(url.absoluteString)")
        #endif

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        guard httpResponse.statusCode == 200 else {
            #if DEBUG
            print("⚠️ [BackendBookAPI] HTTP Error: \(httpResponse.statusCode) for normalize")
            #endif
            throw APIError.httpError(httpResponse.statusCode)
        }

        let result = try JSONDecoder().decode([String: String?].self, from: data)
        #if DEBUG
        print("✅ [BackendBookAPI] Successfully normalized \(result.count) genres")
        #endif
        return result
    }
}
