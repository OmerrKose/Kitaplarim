//
//  KitaplarimBackupData+Mapping.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import Foundation

extension KitaplarimBackupData {
    /// Duplicate-detection key for restore: lowercased, trimmed title and first author.
    nonisolated static func dedupKey(title: String, firstAuthor: String?) -> String {
        let t = title.lowercased().trimmingCharacters(in: .whitespaces)
        let a = (firstAuthor ?? "").lowercased().trimmingCharacters(in: .whitespaces)
        return "\(t)|\(a)"
    }
}

extension KitaplarimBackupData.BookBackupItem {
    nonisolated init(_ book: Book) {
        self.init(
            id: book.id,
            title: book.title,
            authors: book.authors,
            isbn: book.isbn,
            pageCount: book.pageCount,
            publisher: book.publisher,
            publishedDate: book.publishedDate,
            descriptionText: book.descriptionText,
            genre: book.genre,
            categories: book.categories,
            tags: book.tags,
            translators: book.translators,
            series: book.series,
            seriesNumber: book.seriesNumber,
            languages: book.languages,
            publicationPlace: book.publicationPlace,
            originalPublishedDate: book.originalPublishedDate,
            purchaseDate: book.purchaseDate,
            purchasePrice: book.purchasePrice,
            purchaseCurrency: book.purchaseCurrency,
            statusRaw: book.status.rawValue,
            addedDate: book.addedDate,
            finishedDate: book.finishedDate,
            rating: book.rating,
            personalNotes: book.personalNotes,
            currentPage: book.currentPage,
            quotes: book.quotes?.map { KitaplarimBackupData.QuoteBackupItem($0) },
            sessions: book.sessions?.map { KitaplarimBackupData.SessionBackupItem($0) },
            listNames: book.lists?.map(\.name),
            thumbnailURL: book.thumbnailURL?.absoluteString,
            coverImageBase64: book.coverImageData?.base64EncodedString()
        )
    }
}

extension KitaplarimBackupData.QuoteBackupItem {
    nonisolated init(_ quote: BookQuote) {
        self.init(id: quote.id, text: quote.text, pageNumber: quote.pageNumber, dateAdded: quote.dateAdded, note: quote.note)
    }
}

extension KitaplarimBackupData.SessionBackupItem {
    nonisolated init(_ session: ReadingSession) {
        self.init(
            id: session.id,
            date: session.date,
            durationSeconds: session.durationSeconds,
            startPage: session.startPage,
            endPage: session.endPage,
            notes: session.notes
        )
    }
}

extension KitaplarimBackupData.ListBackupItem {
    nonisolated init(_ list: LibraryList) {
        self.init(
            id: list.id,
            name: list.name,
            symbolName: list.symbolName,
            hexColor: list.hexColor,
            createdDate: list.createdDate,
            bookOrder: list.bookOrder
        )
    }
}

extension LibraryList {
    nonisolated convenience init(backup item: KitaplarimBackupData.ListBackupItem) {
        self.init(
            id: item.id,
            name: item.name,
            symbolName: item.symbolName,
            createdDate: item.createdDate,
            bookOrder: item.bookOrder ?? []
        )
        hexColor = item.hexColor
    }
}

extension Book {
    /// Rebuilds a book with its quotes, sessions and list memberships; `lists` maps list names to already inserted lists.
    nonisolated convenience init(backup item: KitaplarimBackupData.BookBackupItem, lists: [String: LibraryList]) {
        self.init(
            id: item.id,
            title: item.title,
            authors: item.authors,
            isbn: item.isbn,
            pageCount: item.pageCount,
            publisher: item.publisher,
            publishedDate: item.publishedDate,
            descriptionText: item.descriptionText,
            genre: item.genre,
            categories: item.categories,
            tags: item.tags,
            translators: item.translators,
            series: item.series,
            seriesNumber: item.seriesNumber,
            languages: item.languages,
            publicationPlace: item.publicationPlace,
            originalPublishedDate: item.originalPublishedDate,
            purchaseDate: item.purchaseDate,
            purchasePrice: item.purchasePrice,
            purchaseCurrency: item.purchaseCurrency,
            status: ReadingStatus(rawValue: item.statusRaw) ?? .wantToRead,
            addedDate: item.addedDate,
            finishedDate: item.finishedDate,
            rating: item.rating,
            personalNotes: item.personalNotes,
            currentPage: item.currentPage
        )

        if let thumb = item.thumbnailURL, let url = URL(string: thumb) {
            thumbnailURL = url
        }
        if let b64 = item.coverImageBase64, let data = Data(base64Encoded: b64) {
            coverImageData = data
        }
        if let quoteItems = item.quotes {
            quotes = quoteItems.map {
                BookQuote(id: $0.id, text: $0.text, pageNumber: $0.pageNumber, dateAdded: $0.dateAdded, note: $0.note)
            }
        }
        if let sessionItems = item.sessions {
            sessions = sessionItems.map {
                ReadingSession(
                    id: $0.id,
                    date: $0.date,
                    durationSeconds: $0.durationSeconds,
                    startPage: $0.startPage,
                    endPage: $0.endPage,
                    notes: $0.notes,
                    book: self
                )
            }
        }
        if let listNames = item.listNames {
            self.lists = listNames.compactMap { lists[$0] }
        }
    }
}
