//
//  SpeechSegmenter.swift
//  Kitaplarim
//

import Foundation
import NaturalLanguage

/// A piece of text spoken as one utterance, with its UTF-16 range in the source text.
nonisolated struct SpeechChunk: Equatable, Sendable {
    let range: NSRange
    let text: String
}

/// Splits text into sentence-sized chunks. One utterance per sentence keeps highlighting,
/// skipping and resuming precise; tiny fragments are merged so the voice doesn't stutter,
/// and very long "sentences" (lists, PDF line soup) are cut at whitespace.
nonisolated enum SpeechSegmenter {
    static func chunks(in text: String, minLength: Int = 40, maxLength: Int = 400) -> [SpeechChunk] {
        let nsText = text as NSString
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text

        var sentenceRanges: [NSRange] = []
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            sentenceRanges.append(contentsOf: split(NSRange(range, in: text), in: nsText, maxLength: maxLength))
            return true
        }

        var chunks: [SpeechChunk] = []
        var pending: NSRange?
        for range in sentenceRanges {
            if let short = pending, NSMaxRange(range) - short.location > maxLength {
                appendIfSpeakable(short, from: nsText, to: &chunks)
                pending = nil
            }
            let merged = pending.map { NSUnionRange($0, range) } ?? range
            if merged.length < minLength {
                pending = merged
            } else {
                appendIfSpeakable(merged, from: nsText, to: &chunks)
                pending = nil
            }
        }
        if let pending {
            appendIfSpeakable(pending, from: nsText, to: &chunks)
        }
        return chunks
    }

    /// Index of the chunk that contains `offset`, or the first chunk starting after it.
    static func chunkIndex(containing offset: Int, in chunks: [SpeechChunk]) -> Int {
        if let index = chunks.firstIndex(where: { NSMaxRange($0.range) > offset }) {
            return index
        }
        return max(chunks.count - 1, 0)
    }

    private static func split(_ range: NSRange, in text: NSString, maxLength: Int) -> [NSRange] {
        guard range.length > maxLength else { return [range] }
        var pieces: [NSRange] = []
        var start = range.location
        let end = NSMaxRange(range)
        while end - start > maxLength {
            let window = NSRange(location: start, length: maxLength)
            let space = text.rangeOfCharacter(from: .whitespacesAndNewlines, options: .backwards, range: window)
            // Break after the last whitespace in the window; hard-cut words longer than the window.
            let cut = space.location != NSNotFound && space.location > start ? NSMaxRange(space) : start + maxLength
            // Never cut inside a surrogate pair / composed character.
            let safeCut = NSMaxRange(text.rangeOfComposedCharacterSequence(at: cut - 1))
            pieces.append(NSRange(location: start, length: safeCut - start))
            start = safeCut
        }
        pieces.append(NSRange(location: start, length: end - start))
        return pieces
    }

    private static func appendIfSpeakable(_ range: NSRange, from text: NSString, to chunks: inout [SpeechChunk]) {
        let substring = text.substring(with: range)
        guard substring.rangeOfCharacter(from: .alphanumerics) != nil else { return }
        chunks.append(SpeechChunk(range: range, text: substring))
    }
}
