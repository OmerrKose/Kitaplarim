//
//  GoogleBooksAPI.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import Foundation

struct GoogleBooksAPI {
    private let baseURL = "https://www.googleapis.com/books/v1/volumes"
    private static let decoder = JSONDecoder()
    
    func searchBooks(query: String) async throws -> [BookItem] {
        guard let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "\(baseURL)?q=\(encodedQuery)&maxResults=40") else {
            throw APIError.invalidURL
        }
        
        // Simple print for debugging
        print("Fetching: \(url.absoluteString)")
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw APIError.requestFailed
        }
        
        let result = try Self.decoder.decode(BookResponse.self, from: data)
        return result.items ?? []
    }
    
    func searchByISBN(isbn: String) async throws -> BookItem? {
        let query = "isbn:\(isbn)"
        let books = try await searchBooks(query: query)
        return books.first
    }
}

enum APIError: Error {
    case invalidURL
    case requestFailed
    case decodingFailed
}

// MARK: - Response Models

struct BookResponse: Codable {
    let items: [BookItem]?
    let totalItems: Int?
}

struct BookItem: Codable, Identifiable {
    let id: String
    let volumeInfo: VolumeInfo
    
    var title: String { volumeInfo.title }
    var authors: [String] { volumeInfo.authors ?? [] }
    var description: String? { volumeInfo.description }
    var publisher: String? { volumeInfo.publisher }
    var publishedDate: String? { volumeInfo.publishedDate }
    var pageCount: Int? { volumeInfo.pageCount }
    var genre: String? { volumeInfo.categories?.first }
    var thumbnailURL: URL? {
        // Convert http to https if needed
        guard let string = volumeInfo.imageLinks?.thumbnail else { return nil }
        let secureString = string.replacingOccurrences(of: "http://", with: "https://")
        return URL(string: secureString)
    }
    
    // Helper to find ISBN-13
    var isbn13: String? {
        volumeInfo.industryIdentifiers?.first(where: { $0.type == "ISBN_13" })?.identifier
    }
}

struct VolumeInfo: Codable {
    let title: String
    let authors: [String]?
    let publisher: String?
    let publishedDate: String?
    let description: String?
    let pageCount: Int?
    let categories: [String]?
    let imageLinks: ImageLinks?
    let industryIdentifiers: [IndustryIdentifier]?
}

struct ImageLinks: Codable {
    let smallThumbnail: String?
    let thumbnail: String?
}

struct IndustryIdentifier: Codable {
    let type: String
    let identifier: String
}
