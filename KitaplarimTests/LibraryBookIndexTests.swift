//
//  LibraryBookIndexTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 22.11.2026.
//

import XCTest
@testable import Kitaplarim

@MainActor
final class LibraryBookIndexTests: XCTestCase {

    func test_existing_matchesISBN10LibraryBookFromISBN13Item() {
        let book = Book(title: "Kitap", authors: [], isbn: "0-306-40615-2")
        let index = LibraryBookIndex([book])

        let item = BookItem(id: "1", title: "Başka Başlık", authors: [], isbn13: "9780306406157")
        XCTAssertTrue(index.existing(for: item) === book)
    }

    func test_existing_matchesISBN13LibraryBookFromISBN10Item() {
        let book = Book(title: "Kitap", authors: [], isbn: "978-0-306-40615-7")
        let index = LibraryBookIndex([book])

        let item = BookItem(id: "1", title: "Başka Başlık", authors: [], isbn13: "0306406152")
        XCTAssertTrue(index.existing(for: item) === book)
    }

    func test_existing_matchesTitleIgnoringCaseDiacriticsAndWhitespace() {
        let book = Book(title: "Kürk Mantolu Madonna", authors: [])
        let index = LibraryBookIndex([book])

        let item = BookItem(id: "1", title: "  kurk mantolu MADONNA ", authors: [])
        XCTAssertTrue(index.existing(for: item) === book)
    }

    func test_existing_returnsNilForUnknownBookAndBlankTitle() {
        let index = LibraryBookIndex([
            Book(title: "Kürk Mantolu Madonna", authors: [], isbn: "9780306406157"),
            Book(title: "  ", authors: [])
        ])

        XCTAssertNil(index.existing(for: BookItem(id: "1", title: "Tutunamayanlar", authors: [], isbn13: "9786050000000")))
        XCTAssertNil(index.existing(for: BookItem(id: "2", title: " ", authors: [])))
    }
}
