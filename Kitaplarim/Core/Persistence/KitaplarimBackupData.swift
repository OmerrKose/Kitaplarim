//
//  KitaplarimBackupData.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation

nonisolated struct KitaplarimBackupData: Codable, Sendable {
    let version: String
    let backupDate: Date
    let deviceName: String
    let books: [BookBackupItem]
    let lists: [ListBackupItem]

    struct BookBackupItem: Codable, Sendable {
        let id: UUID
        let title: String
        let authors: [String]
        let isbn: String?
        let pageCount: Int?
        let publisher: String?
        let publishedDate: String?
        let descriptionText: String?
        let genre: String?
        let categories: [String]?
        let tags: [String]?
        let translators: [String]?
        let series: String?
        let seriesNumber: String?
        let languages: [String]?
        let publicationPlace: String?
        let originalPublishedDate: String?
        let purchaseDate: Date?
        let purchasePrice: Double?
        let purchaseCurrency: String?
        let statusRaw: String
        let addedDate: Date
        let finishedDate: Date?
        let rating: Int?
        let personalNotes: String?
        let currentPage: Int?
        let quotes: [QuoteBackupItem]?
        let sessions: [SessionBackupItem]?
        let listNames: [String]?
        let thumbnailURL: String?
        let coverImageBase64: String?
    }

    struct QuoteBackupItem: Codable, Sendable {
        let id: UUID
        let text: String
        let pageNumber: Int?
        let dateAdded: Date
        let note: String?
    }

    struct SessionBackupItem: Codable, Sendable {
        let id: UUID
        let date: Date
        let durationSeconds: Double
        let startPage: Int
        let endPage: Int
        let notes: String?
    }

    struct ListBackupItem: Codable, Sendable {
        let id: UUID
        let name: String
        let symbolName: String
        let hexColor: String?
        let createdDate: Date
        let bookOrder: [UUID]?
    }
}
