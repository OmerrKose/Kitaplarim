//
//  OpenLibraryAPI.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import Foundation

struct OpenLibraryAPI {
    private static let decoder = JSONDecoder()
    
    // MARK: - General Search
    
    func searchBooks(query: String) async throws -> [BookItem] {
        var components = URLComponents(string: "https://openlibrary.org/search.json")
        components?.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "limit", value: "20"),
            URLQueryItem(name: "fields", value: "key,title,author_name,cover_i,first_publish_year,number_of_pages_median,publisher,isbn,subject")
        ]

        guard let url = components?.url else {
            throw APIError.invalidURL
        }
        
        #if DEBUG
        print("Fetching search results")
        #endif
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw APIError.requestFailed
        }
        
        let result = try Self.decoder.decode(OpenLibrarySearchResponse.self, from: data)
        return result.docs.map { $0.toBookItem() }
    }
    
    // MARK: - ISBN Lookup (uses the Books API for richer data)
    
    func searchByISBN(isbn: String) async throws -> BookItem? {
        var components = URLComponents(string: "https://openlibrary.org/api/books")
        components?.queryItems = [
            URLQueryItem(name: "bibkeys", value: "ISBN:\(isbn)"),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "jscmd", value: "data")
        ]

        guard let url = components?.url else {
            throw APIError.invalidURL
        }
        
        #if DEBUG
        print("Fetching ISBN data")
        #endif
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw APIError.requestFailed
        }
        
        // Response is a dictionary keyed by "ISBN:<number>"
        let result = try Self.decoder.decode([String: OpenLibraryBookData].self, from: data)
        
        guard let bookData = result["ISBN:\(isbn)"] else {
            return nil
        }
        
        return bookData.toBookItem(isbn: isbn)
    }
}

// MARK: - API Error

enum APIError: Error {
    case invalidURL
    case requestFailed
    case decodingFailed
}

// MARK: - Search Response Models

struct OpenLibrarySearchResponse: Codable {
    let numFound: Int
    let docs: [OpenLibrarySearchDoc]
}

struct OpenLibrarySearchDoc: Codable {
    let key: String
    let title: String
    let author_name: [String]?
    let cover_i: Int?
    let first_publish_year: Int?
    let number_of_pages_median: Int?
    let publisher: [String]?
    let isbn: [String]?
    let subject: [String]?
    
    func toBookItem() -> BookItem {
        let coverURL: URL? = {
            guard let coverId = cover_i else { return nil }
            return URL(string: "https://covers.openlibrary.org/b/id/\(coverId)-M.jpg")
        }()
        
        // Try to find an ISBN-13 (starts with 978 or 979, length 13)
        let isbn13 = isbn?.first(where: { $0.count == 13 && ($0.hasPrefix("978") || $0.hasPrefix("979")) })
        
        return BookItem(
            id: key,
            title: title,
            authors: author_name ?? [],
            description: nil,
            publisher: publisher?.first,
            publishedDate: first_publish_year.map { String($0) },
            pageCount: number_of_pages_median,
            genre: subject?.first,
            thumbnailURL: coverURL,
            isbn13: isbn13
        )
    }
}

// MARK: - ISBN Lookup Response Models (Books API)

struct OpenLibraryBookData: Codable {
    let title: String
    let authors: [OpenLibraryAuthor]?
    let number_of_pages: Int?
    let publishers: [OpenLibraryPublisher]?
    let publish_date: String?
    let cover: OpenLibraryCover?
    let subjects: [OpenLibrarySubject]?
    let identifiers: OpenLibraryIdentifiers?
    
    func toBookItem(isbn: String) -> BookItem {
        let coverURL = cover.flatMap { URL(string: $0.medium ?? $0.large ?? $0.small ?? "") }
        let isbn13 = identifiers?.isbn_13?.first ?? isbn
        
        return BookItem(
            id: "ISBN:\(isbn)",
            title: title,
            authors: authors?.map { $0.name } ?? [],
            description: nil,
            publisher: publishers?.first?.name,
            publishedDate: publish_date,
            pageCount: number_of_pages,
            genre: subjects?.first?.name,
            thumbnailURL: coverURL,
            isbn13: isbn13
        )
    }
}

struct OpenLibraryAuthor: Codable {
    let name: String
    let url: String?
}

struct OpenLibraryPublisher: Codable {
    let name: String
}

struct OpenLibraryCover: Codable {
    let small: String?
    let medium: String?
    let large: String?
}

struct OpenLibrarySubject: Codable {
    let name: String
    let url: String?
}

struct OpenLibraryIdentifiers: Codable {
    let isbn_10: [String]?
    let isbn_13: [String]?
    let openlibrary: [String]?
}

