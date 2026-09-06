//
//  GoogleBooksAPI.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.03.2026.
//

import Foundation

struct GoogleBooksAPI: Sendable {
    private let baseURL = "https://www.googleapis.com/books/v1"

    // Optional: add a free API key from console.cloud.google.com for higher quota.
    // Without a key the API still works for personal use (shared IP quota).
    // Set via GoogleBooksAPI(apiKey: "your_key") or via xcconfig
    private let apiKey: String?
    private let session: URLSession

    nonisolated init(apiKey: String? = nil, session: URLSession = URLSession.shared) {
        self.apiKey = apiKey
        self.session = session
    }

    func searchBooks(query: String) async throws -> [BookItem] {
        var components = URLComponents(string: "\(baseURL)/volumes")!
        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "maxResults", value: "20"),
            URLQueryItem(name: "printType", value: "books"),
            URLQueryItem(name: "hl", value: "tr")
        ]
        if let apiKey {
            queryItems.append(URLQueryItem(name: "key", value: apiKey))
        }
        components.queryItems = queryItems

        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        let httpResponse = response as? HTTPURLResponse
        let statusCode = httpResponse?.statusCode ?? 0

        guard statusCode == 200 else {
            // Status kodu hata mesajında görünsün: 403 = kota aşımı, 429 = rate limit
            throw APIError.httpError(statusCode)
        }

        let result: GoogleBooksResponse
        do {
            result = try JSONDecoder().decode(GoogleBooksResponse.self, from: data)
        } catch {
            #if DEBUG
            print("[GoogleBooksAPI] Decoding error: \(error)")
            #endif
            throw AppError.decodingFailed(underlying: error)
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
        // Google Books serves covers over HTTP — force HTTPS, upgrade zoom to 2 for crisp retina covers and remove curly edge
        let thumbnailURL = info.imageLinks?.thumbnail
            .flatMap { rawUrl -> URL? in
                var cleaned = rawUrl.replacingOccurrences(of: "http://", with: "https://")
                cleaned = cleaned.replacingOccurrences(of: "zoom=1", with: "zoom=2")
                cleaned = cleaned.replacingOccurrences(of: "&edge=curl", with: "")
                return URL(string: cleaned)
            }

        return BookItem(
            id: "GB:\(id)",
            title: info.title,
            authors: info.authors ?? [],
            description: info.description,
            publisher: info.publisher,
            publishedDate: info.publishedDate,
            pageCount: info.pageCount,
            genre: BookGenreNormalizer.normalize(info.categories?.first),
            thumbnailURL: thumbnailURL,
            isbn13: isbn13
        )
    }
}
