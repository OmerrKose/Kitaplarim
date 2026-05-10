//
//  ScannerViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import SwiftUI
import Observation

/// ViewModel for managing batch barcode scanning.
/// Accumulates multiple scanned ISBNs and performs lookups in the background.
@Observable
class ScannerViewModel {
    /// List of successfully looked-up books from scanned ISBNs
    var scannedBooks: [BookItem] = []
    
    /// Loading state for current ISBN lookup
    var isLookingUp = false
    
    /// Error message from the last failed lookup
    var lastError: String?
    
    /// Set of already-scanned ISBNs to prevent duplicates
    private var scannedISBNs: Set<String> = []
    
    private let api = OpenLibraryAPI()
    private let googleBooksAPI = GoogleBooksAPI()
    
    /// Number of books successfully scanned and looked up
    var scannedCount: Int { scannedBooks.count }
    
    /// Processes a scanned ISBN by looking it up via the API and adding to the scanned books list.
    /// Prevents duplicate ISBNs from being processed multiple times.
    /// - Parameter isbn: The ISBN barcode string to lookup
    func addScannedISBN(_ isbn: String) {
        // Prevent duplicate scans
        guard !scannedISBNs.contains(isbn) else { return }
        scannedISBNs.insert(isbn)
        
        isLookingUp = true
        lastError = nil
        
        Task { @MainActor in
            do {
                if let book = try await api.searchByISBN(isbn: isbn) {
                    scannedBooks.append(book)
                } else {
                    // Fallback 1: Open Library text search with ISBN
                    let results = try await api.searchBooks(query: isbn)
                    if let first = results.first {
                        scannedBooks.append(first)
                    } else {
                        // Fallback 2: Google Books
                        let gbResults = try await googleBooksAPI.searchBooks(query: isbn)
                        if let first = gbResults.first {
                            scannedBooks.append(first)
                        } else {
                            lastError = "No book found for ISBN: \(isbn)"
                            // Allow retry — remove so same ISBN can be scanned again
                            scannedISBNs.remove(isbn)
                        }
                    }
                }
            } catch {
                lastError = "Lookup failed: \(error.localizedDescription)"
                // Remove from set so user can retry
                scannedISBNs.remove(isbn)
            }
            isLookingUp = false
        }
    }
    
    /// Removes books at the specified indices from the scanned list.
    /// Also removes their ISBNs from the scannedISBNs set.
    /// - Parameter offsets: Index set of books to remove
    func removeBook(at offsets: IndexSet) {
        let booksToRemove = offsets.map { scannedBooks[$0] }
        for book in booksToRemove {
            if let isbn = book.isbn13 {
                scannedISBNs.remove(isbn)
            }
        }
        scannedBooks.remove(atOffsets: offsets)
    }
    
    /// Resets the ViewModel to initial state, clearing all scanned books and ISBNs.
    func reset() {
        scannedBooks.removeAll()
        scannedISBNs.removeAll()
        isLookingUp = false
        lastError = nil
    }
}
