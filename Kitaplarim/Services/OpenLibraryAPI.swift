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
