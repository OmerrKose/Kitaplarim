//
//  SpeechSegmenterTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 21.11.2026.
//

import XCTest
@testable import Kitaplarim

final class SpeechSegmenterTests: XCTestCase {
    private let text = """
    Hayat bir yolculuktur ve her yolculuk bir adımla başlar. Dr. Ahmet Bey sabah erkenden kalktı, pencereyi açtı ve uzun uzun dışarı baktı. Evet. Sonra çayını demledi.

    İkinci paragraf burada başlıyor; okuyucu bunun ayrı bir cümle olduğunu fark etmeli.
    """

    func test_chunks_mapBackToSourceText() {
        let chunks = SpeechSegmenter.chunks(in: text)
        let nsText = text as NSString

        XCTAssertFalse(chunks.isEmpty)
        for chunk in chunks {
            XCTAssertEqual(nsText.substring(with: chunk.range), chunk.text)
            XCTAssertNotNil(chunk.text.rangeOfCharacter(from: .alphanumerics), "no empty/punctuation-only chunks")
        }
        // In order, non-overlapping.
        for (previous, next) in zip(chunks, chunks.dropFirst()) {
            XCTAssertLessThanOrEqual(NSMaxRange(previous.range), next.range.location)
        }
    }

    func test_chunks_mergeVeryShortSentences() {
        let chunks = SpeechSegmenter.chunks(in: text)
        XCTAssertFalse(chunks.contains { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) == "Evet." })
    }

    func test_chunks_splitLongSentenceAtWhitespaceWithinLimit() {
        let long = Array(repeating: "kelime", count: 300).joined(separator: " ") + "."
        let chunks = SpeechSegmenter.chunks(in: long, maxLength: 100)

        XCTAssertGreaterThan(chunks.count, 1)
        XCTAssertTrue(chunks.allSatisfy { $0.range.length <= 100 })
        XCTAssertEqual(chunks.map(\.text).joined(), long)
        XCTAssertTrue(chunks.dropLast().allSatisfy { $0.text.hasSuffix(" ") }, "cuts fall on whitespace, never inside a word")
    }

    func test_chunkIndex_resumesAtChunkContainingOffset() {
        let chunks = SpeechSegmenter.chunks(in: text)
        XCTAssertGreaterThan(chunks.count, 1)
        let second = chunks[1]

        XCTAssertEqual(SpeechSegmenter.chunkIndex(containing: 0, in: chunks), 0)
        XCTAssertEqual(SpeechSegmenter.chunkIndex(containing: second.range.location + 3, in: chunks), 1)
        XCTAssertEqual(SpeechSegmenter.chunkIndex(containing: (text as NSString).length + 50, in: chunks), chunks.count - 1)
    }

    func test_chunks_emptyOrWhitespaceText_hasNoChunks() {
        XCTAssertTrue(SpeechSegmenter.chunks(in: "").isEmpty)
        XCTAssertTrue(SpeechSegmenter.chunks(in: "  \n\n ... ").isEmpty)
    }

    // MARK: - PDF Text Normalization (T-15)

    func test_normalizePDFText_joinsHyphenatedWordsAndInParagraphNewlines() {
        let raw = "Uzun bir kelime-\nsi burada devam\nediyor.\n\nİkinci paragraf\nayrı kalmalı."
        let normalized = SpeechSegmenter.normalizePDFText(raw)
        XCTAssertEqual(normalized, "Uzun bir kelimesi burada devam ediyor.\n\nİkinci paragraf ayrı kalmalı.")
    }

    func test_normalizePDFText_stripsStandalonePageNumbers() {
        let raw = "Birinci satır.\n\n- 42 -\n\nİkinci satır.\n123\n"
        let normalized = SpeechSegmenter.normalizePDFText(raw)
        XCTAssertEqual(normalized, "Birinci satır.\n\nİkinci satır.")
    }
}
