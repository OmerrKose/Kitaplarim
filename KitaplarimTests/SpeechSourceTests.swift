//
//  SpeechSourceTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 22.11.2026.
//

import XCTest
@testable import Kitaplarim

final class SpeechSourceTests: XCTestCase {
    func test_resumeOffset_keepsSavedSpotInsideOrRightAfterVisibleRange() {
        let visible = NSRange(location: 100, length: 50)

        XCTAssertEqual(SpeechSource.resumeOffset(saved: 100, visible: visible), 100)
        XCTAssertEqual(SpeechSource.resumeOffset(saved: 149, visible: visible), 149)
        XCTAssertEqual(SpeechSource.resumeOffset(saved: 150, visible: visible), 150)
    }

    func test_resumeOffset_startsAtVisibleTopWhenSavedSpotIsOffScreen() {
        let visible = NSRange(location: 100, length: 50)

        XCTAssertEqual(SpeechSource.resumeOffset(saved: 99, visible: visible), 100)
        XCTAssertEqual(SpeechSource.resumeOffset(saved: 151, visible: visible), 100)
        XCTAssertEqual(SpeechSource.resumeOffset(saved: 0, visible: NSRange(location: 0, length: 0)), 0)
    }

    func test_firstSpeakableSegment_skipsUnitsWithoutTextAndResetsOffset() {
        let pages = ["", "  —  ", "Üçüncü sayfa burada başlıyor ve sesli okunacak kadar uzun bir cümle içeriyor."]
        let source = SpeechSource(title: "Test", unitCount: pages.count, artwork: nil, text: { pages[$0] })

        let segment = source.firstSpeakableSegment(from: 0, offset: 500)

        XCTAssertEqual(segment?.unit, 2)
        XCTAssertEqual(segment?.chunkIndex, 0)
        XCTAssertNil(source.firstSpeakableSegment(from: 3, offset: 0))
    }
}
