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

    nonisolated init(
        baseURL: URL = URL(string: "http://localhost:5050/api/v1/books")!,
        session: URLSession = URLSession.shared
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    /// Searches your local PostgreSQL database catalog with trigram fuzzy matching.
    /// On cache miss, the backend fetches from Open Library, stores it, and returns it.
    func searchBooks(query: String) async throws -> [BookItem] {
        guard var components = URLComponents(url: baseURL.appendingPathComponent("search"), resolvingAgainstBaseURL: true) else {
            throw APIError.invalidURL
        }
        components.queryItems = [URLQueryItem(name: "q", value: query)]

        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }

        return try JSONDecoder().decode([BookItem].self, from: data)
    }

    /// Looks up a book by ISBN from your local database catalog.
    /// On cache miss, the backend fetches from Open Library, stores it, and returns it.
    func searchByISBN(isbn: String) async throws -> BookItem? {
        let cleanIsbn = isbn.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "-", with: "")

        let url = baseURL.appendingPathComponent("isbn").appendingPathComponent(cleanIsbn)

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.requestFailed
        }

        if httpResponse.statusCode == 404 {
            return nil
        }

        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }

        return try JSONDecoder().decode(BookItem.self, from: data)
    }
}
