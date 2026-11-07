//
//  ISBNTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 07.11.2026.
//

import XCTest
@testable import Kitaplarim

final class ISBNTests: XCTestCase {

    func testClean_removesDashesSpacesEqualsAndQuotes() {
        XCTAssertEqual(ISBN.clean("978-605-123-456-7"), "9786051234567")
        XCTAssertEqual(ISBN.clean(" 978 605 123 456 7 "), "9786051234567")
        XCTAssertEqual(ISBN.clean("=\"9786051234567\""), "9786051234567")
        XCTAssertEqual(ISBN.clean("=9786051234567"), "9786051234567")
        XCTAssertEqual(ISBN.clean("\"9786051234567\""), "9786051234567")
        XCTAssertNil(ISBN.clean(""))
        XCTAssertNil(ISBN.clean("   "))
        XCTAssertNil(ISBN.clean(nil))
    }

    func testClean_handlesXChecksum() {
        XCTAssertEqual(ISBN.clean("0-8044-2957-x"), "080442957X")
        XCTAssertEqual(ISBN.clean("080442957X"), "080442957X")
    }

    func testIsValid10() {
        // Valid ISBN-10 with numeric check digit
        XCTAssertTrue(ISBN.isValid10("0-306-40615-2"))
        XCTAssertTrue(ISBN.isValid10("0306406152"))

        // Valid ISBN-10 with 'X' check digit
        XCTAssertTrue(ISBN.isValid10("0-8044-2957-X"))
        XCTAssertTrue(ISBN.isValid10("0-8044-2957-x"))
        XCTAssertTrue(ISBN.isValid10("359821507X"))

        // Invalid ISBN-10 checksum
        XCTAssertFalse(ISBN.isValid10("0-306-40615-3"))
        XCTAssertFalse(ISBN.isValid10("0-8044-2957-5"))

        // Invalid lengths or characters
        XCTAssertFalse(ISBN.isValid10("12345"))
        XCTAssertFalse(ISBN.isValid10("9780306406157"))
        XCTAssertFalse(ISBN.isValid10(nil))
    }

    func testIsValid13() {
        // Valid Turkish ISBN-13
        XCTAssertTrue(ISBN.isValid13("978-975-07-1853-3"))
        XCTAssertTrue(ISBN.isValid13("9789750718533"))

        // Valid International ISBN-13
        XCTAssertTrue(ISBN.isValid13("978-0-306-40615-7"))
        XCTAssertTrue(ISBN.isValid13("9780306406157"))

        // Invalid checksum
        XCTAssertFalse(ISBN.isValid13("978-975-07-1853-4"))
        XCTAssertFalse(ISBN.isValid13("9780306406158"))

        // Invalid lengths or characters
        XCTAssertFalse(ISBN.isValid13("978030640615"))
        XCTAssertFalse(ISBN.isValid13("97803064061579"))
        XCTAssertFalse(ISBN.isValid13("0306406152"))
        XCTAssertFalse(ISBN.isValid13(nil))
    }

    func testIsbn10To13Conversion() {
        // 0-306-40615-2 -> 9780306406157
        XCTAssertEqual(ISBN.isbn10To13("0-306-40615-2"), "9780306406157")

        // 0-8044-2957-X -> 9780804429573
        XCTAssertEqual(ISBN.isbn10To13("0-8044-2957-X"), "9780804429573")

        // 359821507X -> 9783598215070
        XCTAssertEqual(ISBN.isbn10To13("359821507X"), "9783598215070")

        // Invalid ISBN-10 produces nil
        XCTAssertNil(ISBN.isbn10To13("0-306-40615-9"))
        XCTAssertNil(ISBN.isbn10To13(nil))
    }

    func testNormalizeTo13() {
        // ISBN-13 stays identical
        XCTAssertEqual(ISBN.normalizeTo13("978-975-07-1853-3"), "9789750718533")

        // ISBN-10 converts to 13
        XCTAssertEqual(ISBN.normalizeTo13("0-306-40615-2"), "9780306406157")
        XCTAssertEqual(ISBN.normalizeTo13("0-8044-2957-X"), "9780804429573")
        XCTAssertEqual(ISBN.normalizeTo13("359821507X"), "9783598215070")

        // Invalid input returns nil
        XCTAssertNil(ISBN.normalizeTo13("123456789"))
        XCTAssertNil(ISBN.normalizeTo13("978-000-000000-0"))
        XCTAssertNil(ISBN.normalizeTo13(nil))
    }

    func testHasTurkishPrefix() {
        XCTAssertTrue(ISBN.hasTurkishPrefix("978-975-07-1853-3"))
        XCTAssertTrue(ISBN.hasTurkishPrefix("978-605-123-456-7"))
        XCTAssertTrue(ISBN.hasTurkishPrefix("975-123-456-7"))
        XCTAssertTrue(ISBN.hasTurkishPrefix("605-123-456-7"))
        XCTAssertFalse(ISBN.hasTurkishPrefix("978-0-306-40615-7"))
        XCTAssertFalse(ISBN.hasTurkishPrefix(nil))
    }
}
