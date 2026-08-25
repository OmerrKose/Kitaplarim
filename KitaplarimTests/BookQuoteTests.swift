//
//  BookQuoteTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 25.02.2026.
//

import XCTest
@testable import Kitaplarim

final class BookQuoteTests: XCTestCase {

    func test_bookQuote_initializationAndEncoding() throws {
        // Given
        let quote = BookQuote(
            text: "Hayatta en hakiki mürşit ilimdir.",
            pageNumber: 15,
            note: "Önemli ilke"
        )

        // When
        let data = try JSONEncoder().encode(quote)
        let decoded = try JSONDecoder().decode(BookQuote.self, from: data)

        // Then
        XCTAssertEqual(decoded.id, quote.id)
        XCTAssertEqual(decoded.text, "Hayatta en hakiki mürşit ilimdir.")
        XCTAssertEqual(decoded.pageNumber, 15)
        XCTAssertEqual(decoded.note, "Önemli ilke")
    }

    func test_book_addsAndRemovesQuotes() {
        // Given
        let book = Book(title: "Nutuk", authors: ["Mustafa Kemal Atatürk"])
        let quote1 = BookQuote(text: "Geldikleri gibi giderler.", pageNumber: 42)
        let quote2 = BookQuote(text: "Yurtta sulh, cihanda sulh.", pageNumber: 88)

        // When
        book.quotes = [quote1, quote2]

        // Then
        XCTAssertEqual(book.safeQuotes.count, 2)
        XCTAssertEqual(book.safeQuotes.first?.text, "Geldikleri gibi giderler.")

        // When removing
        book.quotes?.removeAll(where: { $0.id == quote1.id })

        // Then
        XCTAssertEqual(book.safeQuotes.count, 1)
        XCTAssertEqual(book.safeQuotes.first?.text, "Yurtta sulh, cihanda sulh.")
    }
}
