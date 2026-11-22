//
//  ReaderDocumentTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 21.11.2026.
//

import XCTest
@testable import Kitaplarim

final class ReaderDocumentTests: XCTestCase {
    /// Builds an unsaved document of the given format.
    private func makeDocument(_ format: ReaderDocumentFormat) -> ReaderDocument {
        ReaderDocument(title: "Belge", fileName: "belge", format: format, byteSize: 1, contentHash: "h")
    }

    func test_updatePosition_pdf_countsCurrentPageAsRead() {
        let document = makeDocument(.pdf)

        document.updatePosition(133, total: 240)

        XCTAssertEqual(document.position, 133)
        XCTAssertEqual(document.totalUnits, 240)
        XCTAssertEqual(document.progress, 134.0 / 240.0, accuracy: 0.0001)
        XCTAssertFalse(document.isFinished)
    }

    func test_updatePosition_text_usesCharacterOffset() {
        let document = makeDocument(.text)

        document.updatePosition(5_600, total: 10_000)

        XCTAssertEqual(document.progress, 0.56, accuracy: 0.0001)
        XCTAssertFalse(document.isFinished)
    }

    func test_updatePosition_reachingEnd_marksFinishedAndMovingBackKeepsIt() {
        let document = makeDocument(.pdf)
        let finishDate = Date(timeIntervalSince1970: 1_000)

        document.updatePosition(239, total: 240, now: finishDate)
        document.updatePosition(10, total: 240)

        XCTAssertEqual(document.finishedAt, finishDate)
        XCTAssertEqual(document.position, 10)
    }

    func test_updatePosition_clampsOutOfRangeValues() {
        let document = makeDocument(.pdf)

        document.updatePosition(-5, total: 10)
        XCTAssertEqual(document.position, 0)

        document.updatePosition(50, total: 10)
        XCTAssertEqual(document.position, 9)
        XCTAssertTrue(document.isFinished)
    }

    func test_updatePosition_zeroTotal_isIgnored() {
        let document = makeDocument(.text)

        document.updatePosition(10, total: 0)

        XCTAssertEqual(document.position, 0)
        XCTAssertEqual(document.progress, 0)
    }

    func test_setFinishedFalse_restoresComputedProgress() {
        let document = makeDocument(.pdf)
        document.updatePosition(49, total: 100)

        document.setFinished(true)
        XCTAssertEqual(document.progress, 1)

        document.setFinished(false)
        XCTAssertNil(document.finishedAt)
        XCTAssertEqual(document.progress, 0.5, accuracy: 0.0001)
    }

    func test_resetProgress_clearsPositionSpeechAndFinish() {
        let document = makeDocument(.text)
        document.updatePosition(999, total: 1_000)
        document.speechOffset = 420

        document.resetProgress()

        XCTAssertEqual(document.position, 0)
        XCTAssertEqual(document.speechOffset, 0)
        XCTAssertEqual(document.progress, 0)
        XCTAssertFalse(document.isFinished)
    }
}
