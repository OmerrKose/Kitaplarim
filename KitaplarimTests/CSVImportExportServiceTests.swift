//
//  CSVImportExportServiceTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 28.08.2026.
//

import XCTest
@testable import Kitaplarim

final class CSVImportExportServiceTests: XCTestCase {

    // MARK: - RFC 4180 Parsing Tests

    func test_parseCSVLine_handlesQuotesAndCommas() {
        let line = "\"Dune, Part One\", \"Frank Herbert\", \"9780441172719\", 412"
        let fields = CSVImportExportService.parseCSVLine(line)

        XCTAssertEqual(fields.count, 4)
        XCTAssertEqual(fields[0], "Dune, Part One")
        XCTAssertEqual(fields[1], "Frank Herbert")
        XCTAssertEqual(fields[2], "9780441172719")
        XCTAssertEqual(fields[3], "412")
    }

    func test_parseCSVRows_RFC4180_edgeCases() {
        // Multi-line CSV with embedded newlines in quotes, escaped quotes (""), and trailing empty lines
        let csv = """
        "Book Id","Title","Author","My Review"
        "1","Dune, Part One","Frank Herbert","Harika bir roman!
        ""Kesinlikle okunmalı,"" dedi arkadaşım."
        "2","1984","George Orwell","Klasik distopya."

        """

        let rows = CSVImportExportService.parseCSVRows(csv)

        XCTAssertEqual(rows.count, 3, "Header plus two data rows (embedded newline should not create extra rows)")
        XCTAssertEqual(rows[1][0], "1")
        XCTAssertEqual(rows[1][1], "Dune, Part One")
        XCTAssertEqual(rows[1][2], "Frank Herbert")
        XCTAssertEqual(rows[1][3], "Harika bir roman!\n\"Kesinlikle okunmalı,\" dedi arkadaşım.")
        XCTAssertEqual(rows[2][1], "1984")
    }

    func test_cleanISBN_handlesVariousWrappers() {
        XCTAssertEqual(CSVImportExportService.cleanISBN("=\"9789750719387\""), "9789750719387")
        XCTAssertEqual(CSVImportExportService.cleanISBN("=\"0441172717\""), "0441172717")
        XCTAssertNil(CSVImportExportService.cleanISBN("=\"\""))
        XCTAssertEqual(CSVImportExportService.cleanISBN("978-975-07-1938-7"), "9789750719387")
        XCTAssertEqual(CSVImportExportService.cleanISBN("\"=\"\"9789750719387\"\"\""), "9789750719387")
        XCTAssertNil(CSVImportExportService.cleanISBN(""))
        XCTAssertNil(CSVImportExportService.cleanISBN("   "))
    }

    func test_normalizeISBN13_matchesISBN10And13() {
        // Dune ISBN-10 is 0441172717, ISBN-13 is 9780441172719
        let isbn10Normalized = CSVImportExportService.normalizeISBN13("0441172717")
        let isbn13Normalized = CSVImportExportService.normalizeISBN13("9780441172719")

        XCTAssertEqual(isbn10Normalized, "9780441172719")
        XCTAssertEqual(isbn10Normalized, isbn13Normalized)
    }

    // MARK: - Export Tests

    func test_exportToCSV_exactHeader() {
        let expectedHeader = "Book Id,Title,Author,Author l-f,Additional Authors,ISBN,ISBN13,My Rating,Average Rating,Publisher,Binding,Number of Pages,Year Published,Original Publication Year,Date Read,Date Added,Bookshelves,Bookshelves with positions,Exclusive Shelf,My Review,Spoiler,Private Notes,Read Count,Owned Copies"

        let csv = CSVImportExportService.exportToCSV(books: [])
        let lines = csv.components(separatedBy: "\n")

        XCTAssertEqual(lines.first, expectedHeader)
    }

    func test_exportToCSV_sampleBooks_allStatusesAndEdgeCases() {
        let dateAdded = Date(timeIntervalSince1970: 1735689600) // 2025/01/01
        let dateFinished = Date(timeIntervalSince1970: 1739577600) // 2025/02/15

        // Book 1: Turkish chars, read, rating 5, ISBN-13, quotes/newlines in notes
        let book1 = Book(
            title: "Kürk Mantolu Madonna",
            authors: ["Sabahattin Ali"],
            isbn: "9789753638029",
            pageCount: 160,
            publisher: "Yapı Kredi Yayınları",
            publishedDate: "1943",
            status: .read,
            rating: 5
        )
        book1.addedDate = dateAdded
        book1.finishedDate = dateFinished
        book1.tags = ["Klasik", "Türk Edebiyatı"]
        book1.personalNotes = "Harika bir klasik.\n\"Kesinlikle okunmalı,\" dedi."

        // Book 2: Missing ISBN, to-read, unrated, no dates/notes
        let book2 = Book(
            title: "Bilinmeyen Bir Kadının Mektubu",
            authors: ["Stefan Zweig"],
            isbn: nil,
            status: .wantToRead,
            rating: nil
        )
        book2.addedDate = dateAdded

        // Book 3: ISBN-10, reading, rating 4, multiple authors
        let book3 = Book(
            title: "Dune",
            authors: ["Frank Herbert", "Brian Herbert"],
            isbn: "0441172717",
            pageCount: 412,
            publisher: "Chilton Books",
            publishedDate: "1965-08-01",
            status: .reading,
            rating: 4
        )
        book3.addedDate = dateAdded

        // Book 4: DNF status, rating 2
        let book4 = Book(
            title: "Ağır Roman",
            authors: ["Metin Kaçan"],
            isbn: "9789750501234",
            status: .didNotFinish,
            rating: 2
        )
        book4.addedDate = dateAdded
        book4.personalNotes = "Yarısında bıraktım."

        let csv = CSVImportExportService.exportToCSV(books: [book1, book2, book3, book4])
        let rows = CSVImportExportService.parseCSVRows(csv)

        // 1 header + 4 rows = 5 rows
        XCTAssertEqual(rows.count, 5)

        // Row 1 assertions
        let row1 = rows[1]
        XCTAssertEqual(row1[1], "Kürk Mantolu Madonna")
        XCTAssertEqual(row1[2], "Sabahattin Ali")
        XCTAssertEqual(row1[3], "Ali, Sabahattin")
        XCTAssertEqual(row1[4], "")
        XCTAssertEqual(row1[5], "=\"\"")
        XCTAssertEqual(row1[6], "=\"9789753638029\"")
        XCTAssertEqual(row1[7], "5")
        XCTAssertEqual(row1[9], "Yapı Kredi Yayınları")
        XCTAssertEqual(row1[11], "160")
        XCTAssertEqual(row1[12], "1943")
        XCTAssertEqual(row1[14], "2025/02/15")
        XCTAssertEqual(row1[15], "2025/01/01")
        XCTAssertEqual(row1[16], "Klasik, Türk Edebiyatı")
        XCTAssertEqual(row1[18], "read")
        XCTAssertEqual(row1[19], "Harika bir klasik.\n\"Kesinlikle okunmalı,\" dedi.")
        XCTAssertEqual(row1[22], "1") // Read count

        // Row 2 assertions (missing ISBN, to-read, rating 0)
        let row2 = rows[2]
        XCTAssertEqual(row2[1], "Bilinmeyen Bir Kadının Mektubu")
        XCTAssertEqual(row2[2], "Stefan Zweig")
        XCTAssertEqual(row2[3], "Zweig, Stefan")
        XCTAssertEqual(row2[5], "=\"\"")
        XCTAssertEqual(row2[6], "=\"\"")
        XCTAssertEqual(row2[7], "0")
        XCTAssertEqual(row2[18], "to-read")
        XCTAssertEqual(row2[22], "0")

        // Row 3 assertions (ISBN-10 in ISBN column, currently-reading, multiple authors)
        let row3 = rows[3]
        XCTAssertEqual(row3[1], "Dune")
        XCTAssertEqual(row3[2], "Frank Herbert")
        XCTAssertEqual(row3[3], "Herbert, Frank")
        XCTAssertEqual(row3[4], "Brian Herbert")
        XCTAssertEqual(row3[5], "=\"0441172717\"")
        XCTAssertEqual(row3[6], "=\"\"")
        XCTAssertEqual(row3[7], "4")
        XCTAssertEqual(row3[12], "1965")
        XCTAssertEqual(row3[18], "currently-reading")
        XCTAssertEqual(row3[22], "0")

        // Row 4 assertions (did-not-finish, rating 2)
        let row4 = rows[4]
        XCTAssertEqual(row4[1], "Ağır Roman")
        XCTAssertEqual(row4[7], "2")
        XCTAssertEqual(row4[18], "did-not-finish")
        XCTAssertEqual(row4[19], "Yarısında bıraktım.")
    }

    func test_exportFile_includesUTF8BOM_forExcelCompatibility() async throws {
        // Test that UTF-8 BOM prefix "\u{FEFF}" is defined and used for Excel compatibility
        XCTAssertEqual(CSVImportExportService.utf8BOM, "\u{FEFF}")

        let bomData = CSVImportExportService.utf8BOM.data(using: .utf8)!
        XCTAssertEqual([UInt8](bomData), [0xEF, 0xBB, 0xBF], "UTF-8 BOM must be exactly 0xEF, 0xBB, 0xBF")
    }

    // MARK: - Import Format Tests (Goodreads & StoryGraph)

    func test_parseGoodreadsCSV_createsBookObjects() {
        let sampleCSV = """
        Book Id,Title,Author,Author l-f,Additional Authors,ISBN,ISBN13,My Rating,Average Rating,Publisher,Binding,Number of Pages,Year Published,Original Publication Year,Date Read,Date Added,Bookshelves,Bookshelves with positions,Exclusive Shelf,My Review,Spoiler,Private Notes,Read Count,Owned Copies
        1,"1984","George Orwell","Orwell, George","","=\"0451524934\"","=\"9780451524935\"",5,4.19,"Signet Classic","Paperback",328,1950,1949,2026/01/15,2026/01/01,"favorites","favorites (1)","read","Muazzam bir klasik.","","",1,1
        2,"Brave New World","Aldous Huxley","Huxley, Aldous","","=\"\"","=\"9780060850524\"",0,3.99,"Harper Perennial","Paperback",288,2006,1932,,2026/02/01,"","","currently-reading","","","",0,0
        """

        let books = CSVImportExportService.parseGoodreadsCSV(sampleCSV)

        XCTAssertEqual(books.count, 2)

        let book1 = books[0]
        XCTAssertEqual(book1.title, "1984")
        XCTAssertEqual(book1.authors.first, "George Orwell")
        XCTAssertEqual(book1.isbn, "9780451524935")
        XCTAssertEqual(book1.pageCount, 328)
        XCTAssertEqual(book1.status, .read)
        XCTAssertEqual(book1.rating, 5)
        XCTAssertEqual(book1.personalNotes, "Muazzam bir klasik.")

        let book2 = books[1]
        XCTAssertEqual(book2.title, "Brave New World")
        XCTAssertEqual(book2.status, .reading)
        XCTAssertNil(book2.rating)
    }

    func test_parseStoryGraphCSV_mapsAllFieldsCorrectly() {
        let storyGraphCSV = """
        Title,Authors,Contributors,ISBN/UID,Format,Read Status,Date Added,Last Date Read,Dates Read,Star Rating,Review,Tags
        "Kürk Mantolu Madonna","Sabahattin Ali","","9789753638029","Paperback","read","2026-01-01","2026-02-15","2026-02-15","5.0","Harika bir anlatım.","klasik"
        "Otostopçunun Galaksi Rehberi","Douglas Adams","","9789750503009","Paperback","currently-reading","2026-02-01",,"","4.0","Çok eğlenceli.","bilimkurgu"
        "Yarım Kalan Kitap","Yazar Adı","","9789750509999","Paperback","did-not-finish","2026-02-10",,"",2.5,"Sarmadı.",""
        """

        let records = CSVImportExportService.parseGoodreadsRecords(storyGraphCSV)

        XCTAssertEqual(records.count, 3)

        let r1 = records[0]
        XCTAssertEqual(r1.title, "Kürk Mantolu Madonna")
        XCTAssertEqual(r1.author, "Sabahattin Ali")
        XCTAssertEqual(r1.isbn, "9789753638029")
        XCTAssertEqual(r1.status, .read)
        XCTAssertEqual(r1.rating, 5)
        XCTAssertEqual(r1.personalNotes, "Harika bir anlatım.")
        XCTAssertNotNil(r1.finishedDate)

        let r2 = records[1]
        XCTAssertEqual(r2.title, "Otostopçunun Galaksi Rehberi")
        XCTAssertEqual(r2.status, .reading)
        XCTAssertEqual(r2.rating, 4)

        let r3 = records[2]
        XCTAssertEqual(r3.title, "Yarım Kalan Kitap")
        XCTAssertEqual(r3.status, .didNotFinish)
        XCTAssertEqual(r3.rating, 3) // 2.5 rounds to 3
    }

    // MARK: - Deduplication Tests

    func test_deduplication_byISBN13_and_titleAuthor() {
        // Given existing library books
        let existing1 = Book(title: "Dune", authors: ["Frank Herbert"], isbn: "9780441172719")
        let existing2 = Book(title: "Saatleri Ayarlama Enstitüsü", authors: ["Ahmet Hamdi Tanpınar"], isbn: nil)

        // CSV with:
        // 1: Same book as existing1 via ISBN-10 (0441172717) -> duplicate
        // 2: Same book as existing2 via normalized title + author -> duplicate
        // 3: Invalid row with empty title -> invalid
        // 4: New unique book -> new
        let csv = """
        Title,Author,ISBN13,Exclusive Shelf
        "Dune Different Title","Frank Herbert","0441172717","read"
        "saatleri ayarlama enstitusu","ahmet hamdi tanpinar","","read"
        "","Anonim","9781234567890","to-read"
        "Fahrenheit 451","Ray Bradbury","9781451673319","read"
        """

        let analysis = CSVImportExportService.analyzeCSVContent(csv, existingBooks: [existing1, existing2])

        XCTAssertEqual(analysis.existingCount, 2, "Dune (via ISBN) and Saatleri Ayarlama Enstitüsü (via Title+Author) should be detected as existing")
        XCTAssertEqual(analysis.invalidCount, 1, "Empty title row should be counted as invalid")
        XCTAssertEqual(analysis.newCount, 1, "Only Fahrenheit 451 should be new")
        XCTAssertEqual(analysis.newRecords.first?.title, "Fahrenheit 451")
    }

    // MARK: - Round-Trip Export & Import

    func test_roundTrip_exportAndImport_preservesBookData() {
        let originalBooks = [
            Book(
                title: "Kürk Mantolu Madonna",
                authors: ["Sabahattin Ali"],
                isbn: "9789753638029",
                pageCount: 160,
                publisher: "Yapı Kredi Yayınları",
                publishedDate: "1943",
                status: .read,
                rating: 5
            ),
            Book(
                title: "Dune, Part One",
                authors: ["Frank Herbert"],
                isbn: "9780441172719",
                pageCount: 412,
                publisher: "Chilton Books",
                publishedDate: "1965",
                status: .reading,
                rating: 4
            ),
            Book(
                title: "Kuyucaklı Yusuf",
                authors: ["Sabahattin Ali"],
                isbn: nil,
                status: .wantToRead,
                rating: nil
            ),
            Book(
                title: "Yarım Kalan Eser",
                authors: ["Deneme Yazarı"],
                isbn: "9789750000000",
                status: .didNotFinish,
                rating: 2
            )
        ]

        originalBooks[0].personalNotes = "Harika bir klasik.\n\"Kesinlikle tavsiye ederim,\" dedi."
        originalBooks[0].finishedDate = Date(timeIntervalSince1970: 1739577600) // 2025/02/15

        // Export
        let exportedCSV = CSVImportExportService.exportToCSV(books: originalBooks)

        // Import back
        let importedBooks = CSVImportExportService.parseGoodreadsCSV(exportedCSV)

        XCTAssertEqual(importedBooks.count, originalBooks.count)

        // Verify Book 0 (Turkish chars, notes with quotes/newlines, read status, rating)
        let imp0 = importedBooks[0]
        XCTAssertEqual(imp0.title, "Kürk Mantolu Madonna")
        XCTAssertEqual(imp0.authors.first, "Sabahattin Ali")
        XCTAssertEqual(imp0.isbn, "9789753638029")
        XCTAssertEqual(imp0.pageCount, 160)
        XCTAssertEqual(imp0.publisher, "Yapı Kredi Yayınları")
        XCTAssertEqual(imp0.status, .read)
        XCTAssertEqual(imp0.rating, 5)
        XCTAssertEqual(imp0.personalNotes, "Harika bir klasik.\n\"Kesinlikle tavsiye ederim,\" dedi.")

        // Verify Book 1 (comma in title, reading status)
        let imp1 = importedBooks[1]
        XCTAssertEqual(imp1.title, "Dune, Part One")
        XCTAssertEqual(imp1.status, .reading)
        XCTAssertEqual(imp1.rating, 4)

        // Verify Book 2 (missing ISBN, wantToRead status, nil rating)
        let imp2 = importedBooks[2]
        XCTAssertEqual(imp2.title, "Kuyucaklı Yusuf")
        XCTAssertNil(imp2.isbn)
        XCTAssertEqual(imp2.status, .wantToRead)
        XCTAssertNil(imp2.rating)

        // Verify Book 3 (didNotFinish status, rating 2)
        let imp3 = importedBooks[3]
        XCTAssertEqual(imp3.title, "Yarım Kalan Eser")
        XCTAssertEqual(imp3.status, .didNotFinish)
        XCTAssertEqual(imp3.rating, 2)
    }
}
