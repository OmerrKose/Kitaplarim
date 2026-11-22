//
//  TextFileDecoderTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 21.11.2026.
//

import XCTest
@testable import Kitaplarim

final class TextFileDecoderTests: XCTestCase {
    private let turkish = "ğüşıöç İĞÜŞÖÇ"

    func test_decode_utf8WithoutBOM() {
        XCTAssertEqual(TextFileDecoder.decode(Data(turkish.utf8)), turkish)
    }

    func test_decode_utf8WithBOM_stripsBOM() {
        XCTAssertEqual(TextFileDecoder.decode(Data([0xEF, 0xBB, 0xBF]) + Data(turkish.utf8)), turkish)
    }

    func test_decode_utf16WithBOM() throws {
        let data = try XCTUnwrap(turkish.data(using: .utf16))
        XCTAssertEqual(TextFileDecoder.decode(data), turkish)
    }

    func test_decode_windows1254_turkishLetters() {
        // "ğüşıöç İĞÜŞÖÇ" as saved by older Windows editors (code page 1254).
        let bytes: [UInt8] = [0xF0, 0xFC, 0xFE, 0xFD, 0xF6, 0xE7, 0x20, 0xDD, 0xD0, 0xDC, 0xDE, 0xD6, 0xC7]
        XCTAssertEqual(TextFileDecoder.decode(Data(bytes)), turkish)
    }
}
