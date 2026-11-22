//
//  ScannerViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 17.02.2026.
//

import SwiftUI
import Observation

/// ViewModel for managing batch barcode scanning.
/// Accumulates multiple scanned ISBNs and performs lookups in the background.
@Observable
@MainActor
final class ScannerViewModel {
    /// List of successfully looked-up books from scanned ISBNs
    var scannedBooks: [BookItem] = []
    
    /// Loading state for current ISBN lookup
    var isLookingUp = false
    
    /// Error message from the last failed lookup
    var lastError: String?
    
    /// Normalized keys (see `scanKey`) of already-scanned ISBNs to prevent duplicates
    private var scannedISBNs: Set<String> = []
    /// Scan key that produced each looked-up book, since the returned ISBN may differ from the scanned one
    private var scanKeyByBookID: [String: String] = [:]
    
    private let searchService: BookSearchServiceProtocol
    private var activeTasks: [String: Task<Void, Never>] = [:] // scan key → Task
    
    init(searchService: BookSearchServiceProtocol? = nil) {
        self.searchService = searchService ?? BookSearchService()
    }
    
    /// Number of books successfully scanned and looked up
    var scannedCount: Int { scannedBooks.count }

    /// Number of books currently being looked up in the background
    var pendingLookupsCount: Int { activeTasks.count }
    /// Processes a scanned ISBN by looking it up via the API and adding to the scanned books list.
    /// Prevents duplicate ISBNs from being processed multiple times.
    /// - Parameter isbn: The ISBN barcode string to lookup
    func addScannedISBN(_ isbn: String) {
        // Prevent duplicate scans
        let key = Self.scanKey(isbn)
        guard !scannedISBNs.contains(key) else { return }
        scannedISBNs.insert(key)
        
        isLookingUp = true
        lastError = nil
        
        let task = Task {
            defer { 
                self.activeTasks.removeValue(forKey: key)
                if self.activeTasks.isEmpty {
                    self.isLookingUp = false
                }
            }
            do {
                let book = try await searchService.lookupISBN(isbn)
                guard !Task.isCancelled else { return }
                if let book { 
                    self.scannedBooks.append(book) 
                    self.scanKeyByBookID[book.id] = key
                } else {
                    self.lastError = "ISBN \(isbn) için kitap bulunamadı"
                    self.scannedISBNs.remove(key)
                }
            } catch is CancellationError {
                // Task cancelled; defer will clean up activeTasks and isLookingUp
            } catch let appError as AppError {
                guard !Task.isCancelled else { return }
                self.scannedISBNs.remove(key)
                switch appError {
                case .serverUnreachable:
                    self.lastError = "Sunucuya şu anda bağlanılamıyor"
                case .networkUnavailable:
                    self.lastError = "İnternet bağlantısı yok."
                default:
                    self.lastError = appError.errorDescription ?? "Sunucuya şu anda bağlanılamıyor"
                }
            } catch {
                guard !Task.isCancelled else { return }
                self.scannedISBNs.remove(key)
                self.lastError = "Sunucuya şu anda bağlanılamıyor"
            }
        }
        activeTasks[key] = task
    }
    
    /// Removes books at the specified indices from the scanned list.
    /// Also releases the ISBNs they were scanned with, so they can be scanned again.
    /// - Parameter offsets: Index set of books to remove
    func removeBook(at offsets: IndexSet) {
        for index in offsets {
            if let key = scanKeyByBookID.removeValue(forKey: scannedBooks[index].id) {
                scannedISBNs.remove(key)
            }
        }
        scannedBooks.remove(atOffsets: offsets)
    }
    
    /// Resets the ViewModel to initial state, clearing all scanned books and ISBNs.
    func reset() {
        activeTasks.values.forEach { $0.cancel() }
        activeTasks.removeAll()
        scannedBooks.removeAll()
        scannedISBNs.removeAll()
        scanKeyByBookID.removeAll()
        isLookingUp = false
        lastError = nil
    }

    /// Same key for ISBN-10/13 and formatting variants of one scan.
    private static func scanKey(_ isbn: String) -> String {
        ISBN.normalizeTo13(isbn) ?? ISBN.clean(isbn) ?? isbn
    }
}
