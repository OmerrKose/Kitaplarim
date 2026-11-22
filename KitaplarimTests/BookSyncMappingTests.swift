//
//  BookSyncMappingTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 22.11.2026.
//

import XCTest
@testable import Kitaplarim

final class BookSyncMappingTests: XCTestCase {

    func test_initSyncDto_invalidId_returnsNil() {
        XCTAssertNil(Book(syncDto: UserBookSyncDto(id: "not-a-uuid", title: "T", authors: [])))
    }

    func test_initSyncDto_mapsFields_andFallsBackToWantToRead() throws {
        let id = UUID()
        let updatedAt = Date(timeIntervalSince1970: 5000)
        let dto = UserBookSyncDto(
            id: id.uuidString,
            title: "Kitap",
            authors: ["Yazar"],
            isbn13: "9781234567897",
            currentPage: 12,
            pageCount: 300,
            status: "bogus",
            rating: 4,
            personalNotes: "Not",
            thumbnailURL: "https://example.com/c.jpg",
            updatedAt: updatedAt,
            loanedTo: "Ali"
        )

        let book = try XCTUnwrap(Book(syncDto: dto))

        XCTAssertEqual(book.id, id)
        XCTAssertEqual(book.title, "Kitap")
        XCTAssertEqual(book.authors, ["Yazar"])
        XCTAssertEqual(book.isbn, "9781234567897")
        XCTAssertEqual(book.currentPage, 12)
        XCTAssertEqual(book.pageCount, 300)
        XCTAssertEqual(book.status, .wantToRead)
        XCTAssertEqual(book.rating, 4)
        XCTAssertEqual(book.personalNotes, "Not")
        XCTAssertEqual(book.thumbnailURL, URL(string: "https://example.com/c.jpg"))
        XCTAssertEqual(book.updatedAt, updatedAt)
        XCTAssertEqual(book.loanedTo, "Ali")
    }

    func test_apply_keepsLocalValuesWhenServerValueMissingOrInvalid() {
        let thumb = URL(string: "https://example.com/local.jpg")
        let book = Book(title: "Eski", authors: ["A"], isbn: "111", pageCount: 200, thumbnailURL: thumb, status: .reading)
        let dto = UserBookSyncDto(
            id: book.id.uuidString,
            title: "Yeni",
            authors: ["B"],
            currentPage: 50,
            status: "bogus"
        )

        book.apply(dto)

        XCTAssertEqual(book.title, "Yeni")
        XCTAssertEqual(book.authors, ["B"])
        XCTAssertEqual(book.currentPage, 50)
        XCTAssertEqual(book.isbn, "111")
        XCTAssertEqual(book.pageCount, 200)
        XCTAssertEqual(book.status, .reading)
        XCTAssertEqual(book.thumbnailURL, thumb)
    }

    func test_apply_validStatus_overwrites() {
        let book = Book(title: "T", authors: [], status: .reading)
        book.apply(UserBookSyncDto(id: book.id.uuidString, title: "T", authors: [], status: ReadingStatus.read.rawValue))
        XCTAssertEqual(book.status, .read)
    }
}
