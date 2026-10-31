//
//  SeriesOrderTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 31.10.2026.
//

import XCTest
@testable import Kitaplarim

final class SeriesOrderTests: XCTestCase {

    // MARK: - Natural Volume Number Sorting

    func test_naturalSorting_ordersTenAfterTwo() {
        XCTAssertTrue(SeriesOrder.isVolumeOrderedBefore("2", "10"))
        XCTAssertFalse(SeriesOrder.isVolumeOrderedBefore("10", "2"))
    }

    func test_naturalSorting_supportsDecimalsWithDotAndComma() {
        // "2" < "2.5" < "10"
        XCTAssertTrue(SeriesOrder.isVolumeOrderedBefore("2", "2.5"))
        XCTAssertTrue(SeriesOrder.isVolumeOrderedBefore("2.5", "10"))

        // Comma decimal: "2,5" treated as 2.5
        XCTAssertTrue(SeriesOrder.isVolumeOrderedBefore("2", "2,5"))
        XCTAssertTrue(SeriesOrder.isVolumeOrderedBefore("2,5", "3"))
    }

    func test_naturalSorting_supportsTextPrefixes() {
        XCTAssertTrue(SeriesOrder.isVolumeOrderedBefore("Kitap 2", "Kitap 10"))
        XCTAssertTrue(SeriesOrder.isVolumeOrderedBefore("Cilt 1.5", "Cilt 2"))
    }

    func test_naturalSorting_handlesNilAndEmpty() {
        // Populated volume numbers should come before nil/empty when ascending
        XCTAssertTrue(SeriesOrder.isVolumeOrderedBefore("1", nil))
        XCTAssertTrue(SeriesOrder.isVolumeOrderedBefore("1", ""))
        XCTAssertFalse(SeriesOrder.isVolumeOrderedBefore(nil, "1"))
        XCTAssertEqual(SeriesOrder.compareVolumeNumbers(nil, nil), .orderedSame)
        XCTAssertEqual(SeriesOrder.compareVolumeNumbers("", "  "), .orderedSame)
    }

    func test_naturalSorting_fullArraySorting() {
        let input = ["10", "2", "2.5", "1", "20", "2.1", "3", nil, ""]
        let sorted = input.sorted { SeriesOrder.isVolumeOrderedBefore($0, $1) }
        let expected = ["1", "2", "2.1", "2.5", "3", "10", "20", nil, ""]
        XCTAssertEqual(sorted, expected)
    }

    // MARK: - Book Comparison

    func test_compareBooks_ordersBySeriesThenVolumeNaturally() {
        let book1 = Book(title: "Yüzük Kardeşliği", authors: ["Tolkien"], series: "Yüzüklerin Efendisi", seriesNumber: "1")
        let book2 = Book(title: "İki Kule", authors: ["Tolkien"], series: "Yüzüklerin Efendisi", seriesNumber: "2")
        let book2_5 = Book(title: "Ara Cilt", authors: ["Tolkien"], series: "Yüzüklerin Efendisi", seriesNumber: "2.5")
        let book10 = Book(title: "Özel Külliyat", authors: ["Tolkien"], series: "Yüzüklerin Efendisi", seriesNumber: "10")

        XCTAssertTrue(SeriesOrder.areBooksOrderedBefore(book1, book2))
        XCTAssertTrue(SeriesOrder.areBooksOrderedBefore(book2, book2_5))
        XCTAssertTrue(SeriesOrder.areBooksOrderedBefore(book2, book10))
        XCTAssertTrue(SeriesOrder.areBooksOrderedBefore(book2_5, book10))
    }

    func test_compareBooks_seriesBooksComeBeforeNonSeriesBooks() {
        let seriesBook = Book(title: "Kralın Dönüşü", authors: ["Tolkien"], series: "Yüzüklerin Efendisi", seriesNumber: "3")
        let nonSeriesBook = Book(title: "Ağacın Şarkısı", authors: ["Tolkien"], series: nil)

        XCTAssertTrue(SeriesOrder.areBooksOrderedBefore(seriesBook, nonSeriesBook))
        XCTAssertFalse(SeriesOrder.areBooksOrderedBefore(nonSeriesBook, seriesBook))
    }

    func test_compareBooks_differentSeriesOrderedAlphabetically() {
        let dune = Book(title: "Dune", authors: ["Frank Herbert"], series: "Dune", seriesNumber: "1")
        let lotr = Book(title: "Yüzük Kardeşliği", authors: ["Tolkien"], series: "Yüzüklerin Efendisi", seriesNumber: "1")

        XCTAssertTrue(SeriesOrder.areBooksOrderedBefore(dune, lotr))
    }

    // MARK: - Formatting Helpers

    func test_formatDisplay_formatsTurkishLabelCorrectly() {
        XCTAssertEqual(
            SeriesOrder.formatDisplay(series: "Yüzüklerin Efendisi", seriesNumber: "2"),
            "Yüzüklerin Efendisi · 2. kitap"
        )
        XCTAssertEqual(
            SeriesOrder.formatDisplay(series: "Yüzüklerin Efendisi", seriesNumber: "2.5"),
            "Yüzüklerin Efendisi · 2.5. kitap"
        )
        XCTAssertEqual(
            SeriesOrder.formatDisplay(series: "Harry Potter", seriesNumber: "3. kitap"),
            "Harry Potter · 3. kitap"
        )
        XCTAssertEqual(
            SeriesOrder.formatDisplay(series: "Dune", seriesNumber: nil),
            "Dune"
        )
        XCTAssertEqual(
            SeriesOrder.formatDisplay(series: "Dune", seriesNumber: " "),
            "Dune"
        )
    }
}
