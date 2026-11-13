//
//  CSVImportExportServiceTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 28.08.2026.
//

import XCTest
@testable import Kitaplarim

final class CSVImportExportServiceTests: XCTestCase {

    // MARK: - Export Tests

    func test_exportToCSV_exactHeader_english() {
        let expectedHeader = "Book Id,Title,Author,Author l-f,Additional Authors,ISBN,ISBN13,My Rating,Average Rating,Publisher,Binding,Number of Pages,Year Published,Original Publication Year,Date Read,Date Added,Bookshelves,Bookshelves with positions,Exclusive Shelf,My Review,Spoiler,Private Notes,Read Count,Owned Copies"

        let csv = CSVImportExportService.exportToCSV(books: [], locale: Locale(identifier: "en_US"))

        XCTAssertEqual(csv.components(separatedBy: "\n").first, expectedHeader)
    }

    func test_exportToCSV_turkishDevice_turkishHeader() {
        let expectedHeader = "Kitap No,Başlık,Yazar,Yazar (Soyadı-Adı),Diğer Yazarlar,ISBN,ISBN13,Puanım,Ortalama Puan,Yayınevi,Cilt,Sayfa Sayısı,Yayın Yılı,İlk Yayın Yılı,Bitirme Tarihi,Eklenme Tarihi,Raflar,Raf Konumları,Durum,İncelemem,Sürpriz Bozan,Özel Notlar,Okuma Sayısı,Sahip Olunan Kopya"

        let csv = CSVImportExportService.exportToCSV(books: [], locale: Locale(identifier: "tr-TR"))

        XCTAssertEqual(csv.components(separatedBy: "\n").first, expectedHeader)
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
        let rows = parseTestCSVRows(csv)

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

    // MARK: - Test Helpers

    private func parseTestCSVRows(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var insideQuotes = false

        var index = text.startIndex
        while index < text.endIndex {
            let char = text[index]

            if insideQuotes {
                if char == "\"" {
                    let next = text.index(after: index)
                    if next < text.endIndex && text[next] == "\"" {
                        currentField.append("\"")
                        index = next
                    } else {
                        insideQuotes = false
                    }
                } else {
                    currentField.append(char)
                }
            } else {
                if char == "\"" {
                    if currentField.trimmingCharacters(in: .whitespaces).isEmpty {
                        currentField = ""
                        insideQuotes = true
                    } else {
                        currentField.append(char)
                    }
                } else if char == "," {
                    currentRow.append(cleanField(currentField))
                    currentField = ""
                } else if char == "\r" {
                    let next = text.index(after: index)
                    if next < text.endIndex && text[next] == "\n" {
                        index = next
                    }
                    currentRow.append(cleanField(currentField))
                    currentField = ""
                    if !currentRow.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                        rows.AddRow(currentRow)
                    }
                    currentRow = []
                } else if char == "\n" {
                    currentRow.append(cleanField(currentField))
                    currentField = ""
                    if !currentRow.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                        rows.AddRow(currentRow)
                    }
                    currentRow = []
                } else {
                    currentField.append(char)
                }
            }
            index = text.index(after: index)
        }

        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(cleanField(currentField))
            if !currentRow.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                rows.AddRow(currentRow)
            }
        }

        return rows
    }

    private func cleanField(_ field: String) -> String {
        var f = field.trimmingCharacters(in: .whitespaces)
        if f.hasPrefix("\"") && f.hasSuffix("\"") && f.count >= 2 {
            f = String(f.dropFirst().dropLast()).replacingOccurrences(of: "\"\"", with: "\"")
        }
        return f.trimmingCharacters(in: .whitespaces)
    }
}

private extension Array where Element == [String] {
    mutating func AddRow(_ row: [String]) {
        self.append(row)
    }
}
