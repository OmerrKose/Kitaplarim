//
//  OpenLibraryAPI.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import Foundation

struct OpenLibraryAPI {
    
    // MARK: - General Search
    
    func searchBooks(query: String) async throws -> [BookItem] {
        guard let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://openlibrary.org/search.json?q=\(encodedQuery)&limit=20&fields=key,title,author_name,cover_i,first_publish_year,number_of_pages_median,publisher,isbn,subject") else {
            throw APIError.invalidURL
        }
        
        print("Fetching: \(url.absoluteString)")
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw APIError.requestFailed
        }
        
        let result = try JSONDecoder().decode(OpenLibrarySearchResponse.self, from: data)
        return result.docs.map { $0.toBookItem() }
    }
    
    // MARK: - ISBN Lookup (uses the Books API for richer data)
    
    func searchByISBN(isbn: String) async throws -> BookItem? {
        guard let url = URL(string: "https://openlibrary.org/api/books?bibkeys=ISBN:\(isbn)&format=json&jscmd=data") else {
            throw APIError.invalidURL
        }
        
        print("Fetching ISBN: \(url.absoluteString)")
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw APIError.requestFailed
        }
        
        // Response is a dictionary keyed by "ISBN:<number>"
        let result = try JSONDecoder().decode([String: OpenLibraryBookData].self, from: data)
        
        guard let bookData = result["ISBN:\(isbn)"] else {
            return nil
        }
        
        return bookData.toBookItem(isbn: isbn)
    }
}
