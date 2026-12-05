//
//  SpeechSource.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import Foundation
import PDFKit
import UIKit

nonisolated struct SpeechSource: Sendable {
    let title: String
    /// One unit for plain text, one unit per page for PDF.
    let unitCount: Int
    let artwork: UIImage?
    /// Returns the text of the given unit; called off the main thread.
    let text: @Sendable (Int) -> String

    nonisolated struct Segment: Sendable {
        let unit: Int
        let chunks: [SpeechChunk]
        /// Chunk to start speaking from.
        let chunkIndex: Int
    }

    static func text(_ text: String, title: String) -> SpeechSource {
        SpeechSource(title: title, unitCount: 1, artwork: nil, text: { _ in text })
    }

    static func pdf(_ pdf: PDFDocument, title: String, artwork: UIImage?, normalized: Bool = false) -> SpeechSource {
        let reader = PDFPageTextReader(url: pdf.documentURL)
        return SpeechSource(title: title, unitCount: pdf.pageCount, artwork: artwork, text: { page in
            let raw = reader.text(ofPage: page)
            return normalized ? SpeechSegmenter.normalizePDFText(raw) : raw
        })
    }

    /// Resumes at `saved` when it lies in (or right after) the visible range; otherwise starts at the top of it.
    static func resumeOffset(saved: Int, visible: NSRange) -> Int {
        let visibleOrJustAfter = NSRange(location: visible.location, length: visible.length + 1)
        return NSLocationInRange(saved, visibleOrJustAfter) ? saved : visible.location
    }

    /// Beginning of the text from `unit` on (at most three units), enough to detect its language.
    func languageSample(from unit: Int) -> String {
        (unit..<min(unit + 3, unitCount)).map { text($0).prefix(2000) }.joined(separator: " ")
    }

    /// Segments `unit`, moving forward to the next unit that has speakable text. Nil at the end of the source.
    func firstSpeakableSegment(from unit: Int, offset: Int) -> Segment? {
        var candidate = unit
        var startOffset = offset
        while candidate < unitCount {
            let chunks = SpeechSegmenter.chunks(in: text(candidate))
            if !chunks.isEmpty {
                return Segment(unit: candidate, chunks: chunks, chunkIndex: SpeechSegmenter.chunkIndex(containing: startOffset, in: chunks))
            }
            candidate += 1
            startOffset = 0
        }
        return nil
    }
}

// Opens its own PDFDocument instead of sharing the one PDFView renders, so pages can be read off the
// main thread; the lock serializes overlapping loads.
nonisolated private final class PDFPageTextReader: @unchecked Sendable {
    private let url: URL?
    private let lock = NSLock()
    private var pdf: PDFDocument?
    private var isOpened = false

    init(url: URL?) {
        self.url = url
    }

    func text(ofPage index: Int) -> String {
        lock.withLock {
            if !isOpened {
                pdf = url.flatMap { PDFDocument(url: $0) }
                isOpened = true
            }
            return pdf?.page(at: index)?.string ?? ""
        }
    }
}
