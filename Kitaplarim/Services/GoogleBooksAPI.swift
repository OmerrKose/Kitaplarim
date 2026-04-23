//
//  GoogleBooksAPI.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.03.2026.
//

import Foundation

struct GoogleBooksAPI {
    private let baseURL = "https://www.googleapis.com/books/v1"

    // Optional: add a free API key from console.cloud.google.com for higher quota.
    // Without a key the API still works for personal use (shared IP quota).
    private let apiKey: String? = nil

    func searchBooks(query: String) async throws -> [BookItem] {
        var components = URLComponents(string: "\(baseURL)/volumes")!
        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "maxResults", value: "20")
        ]
        if let apiKey {
            queryItems.append(URLQueryItem(name: "key", value: apiKey))
        }
        components.queryItems = queryItems

        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await URLSession.shared.data(from: url)
        let httpResponse = response as? HTTPURLResponse
        let statusCode = httpResponse?.statusCode ?? 0

        guard statusCode == 200 else {
            // Status kodu hata mesajında görünsün: 403 = kota aşımı, 429 = rate limit
            throw APIError.httpError(statusCode)
        }

        guard let result = try? JSONDecoder().decode(GoogleBooksResponse.self, from: data) else {
            throw APIError.decodingFailed
        }

        return result.items?.compactMap { $0.toBookItem() } ?? []
    }
}

// MARK: - Response Models (private)

private struct GoogleBooksResponse: Decodable {
    let items: [GoogleBooksVolume]?
}

private struct GoogleBooksVolume: Decodable {
    let id: String
    let volumeInfo: VolumeInfo

    struct VolumeInfo: Decodable {
        let title: String
        let authors: [String]?
        let description: String?
        let publisher: String?
        let publishedDate: String?
        let pageCount: Int?
        let categories: [String]?
        let imageLinks: ImageLinks?
        let industryIdentifiers: [IndustryIdentifier]?

        struct ImageLinks: Decodable {
            let thumbnail: String?
        }

        struct IndustryIdentifier: Decodable {
            let type: String
            let identifier: String
        }
    }

    func toBookItem() -> BookItem {
        let info = volumeInfo
        let isbn13 = info.industryIdentifiers?
            .first { $0.type == "ISBN_13" }?.identifier
        // Google Books serves covers over HTTP — force HTTPS
        let thumbnailURL = info.imageLinks?.thumbnail
            .flatMap { URL(string: $0.replacingOccurrences(of: "http://", with: "https://")) }

        return BookItem(
            id: "GB:\(id)",
            title: info.title,
            authors: info.authors ?? [],
            description: info.description,
            publisher: info.publisher,
            publishedDate: info.publishedDate,
            pageCount: info.pageCount,
            genre: info.categories?.first,
            thumbnailURL: thumbnailURL,
            isbn13: isbn13
        )
    }
}
