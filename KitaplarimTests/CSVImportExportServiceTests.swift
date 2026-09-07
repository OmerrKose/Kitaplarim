//
//  CSVImportExportServiceTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 28.08.2026.
//

import XCTest
@testable import Kitaplarim

final class CSVImportExportServiceTests: XCTestCase {

    func test_parseCSVLine_handlesQuotesAndCommas() {
        // Given
        let line = "\"Dune, Part One\", \"Frank Herbert\", \"9780441172719\", 412"

        // When
        let fields = CSVImportExportService.parseCSVLine(line)

        // Then
        XCTAssertEqual(fields.count, 4)
        XCTAssertEqual(fields[0], "Dune, Part One")
        XCTAssertEqual(fields[1], "Frank Herbert")
        XCTAssertEqual(fields[2], "9780441172719")
        XCTAssertEqual(fields[3], "412")
    }

    func test_parseGoodreadsCSV_createsBookObjects() {
        // Given
        let sampleCSV = """
        Title,Author,ISBN13,Number of Pages,Publisher,Exclusive Shelf,My Rating,Date Added
        "1984","George Orwell","9780451524935","328","Signet Classic","read","5","2026/01/15"
        "Brave New World","Aldous Huxley","9780060850524","288","Harper Perennial","currently-reading","0","2026/02/01"
        """

        // When
        let books = CSVImportExportService.parseGoodreadsCSV(sampleCSV)

        // Then
        XCTAssertEqual(books.count, 2)

        let book1 = books[0]
        XCTAssertEqual(book1.title, "1984")
        XCTAssertEqual(book1.authors.first, "George Orwell")
        XCTAssertEqual(book1.isbn, "9780451524935")
        XCTAssertEqual(book1.pageCount, 328)
        XCTAssertEqual(book1.status, .read)
        XCTAssertEqual(book1.rating, 5)

        let book2 = books[1]
        XCTAssertEqual(book2.title, "Brave New World")
        XCTAssertEqual(book2.status, .reading)
    }

    func test_exportToCSV_formatsBooksCorrectly() {
        // Given
        let book = Book(
            title: "Fahrenheit 451",
            authors: ["Ray Bradbury"],
            isbn: "9781451673319",
            pageCount: 256,
            publisher: "Simon & Schuster",
            status: .read,
            rating: 5
        )

        // When
        let csvOutput = CSVImportExportService.exportToCSV(books: [book], locale: Locale(identifier: "en"))

        // Then
        XCTAssertTrue(csvOutput.contains("Title,Author,ISBN,Status"))
        XCTAssertTrue(csvOutput.contains("\"Fahrenheit 451\""))
        XCTAssertTrue(csvOutput.contains("\"Ray Bradbury\""))
        XCTAssertTrue(csvOutput.contains("9781451673319"))
        XCTAssertTrue(csvOutput.contains("Read"))
    }
}
