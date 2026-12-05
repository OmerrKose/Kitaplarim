//
//  SpeechSegmenter.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import Foundation
import NaturalLanguage

nonisolated struct SpeechChunk: Equatable, Sendable {
    /// UTF-16 range of `text` in the source text.
    let range: NSRange
    let text: String
}

nonisolated enum SpeechSegmenter {
    /// Normalizes PDF-extracted text for natural speech and flowing transcript display:
    /// joins line-end hyphenations ("kelime-\nsi" -> "kelimesi"), strips standalone page-number lines,
    /// and collapses single in-paragraph line breaks to spaces while keeping paragraph breaks.
    static func normalizePDFText(_ raw: String) -> String {
        guard !raw.isEmpty else { return "" }
        var text = raw.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")

        // 1. Remove standalone page-number lines (e.g. "12", "- 12 -", "— 45 —")
        let filteredLines = text.split(separator: "\n", omittingEmptySubsequences: false).filter { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return true }
            let stripped = trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "-–—• "))
            return stripped.isEmpty || !stripped.allSatisfy(\.isNumber)
        }
        text = filteredLines.joined(separator: "\n")

        // 2. Join line-end hyphenated words across line breaks (Unicode letters)
        if let hyphenRegex = try? NSRegularExpression(pattern: #"(\p{L})-\s*\n\s*(\p{L})"#) {
            let fullRange = NSRange(location: 0, length: (text as NSString).length)
            text = hyphenRegex.stringByReplacingMatches(in: text, range: fullRange, withTemplate: "$1$2")
        }

        // 3. Preserve paragraph breaks (\n\n+), turn single newlines into spaces
        let paragraphs = text.components(separatedBy: "\n\n").compactMap { para -> String? in
            let joined = para
                .replacingOccurrences(of: "\n", with: " ")
                .replacingOccurrences(of: #"[ \t]{2,}"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return joined.isEmpty ? nil : joined
        }
        return paragraphs.joined(separator: "\n\n")
    }

    /// Splits text into sentence-sized chunks, merging tiny fragments and cutting overlong ones at whitespace.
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

    /// Cuts `range` into pieces of at most `maxLength`, breaking at whitespace where possible.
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

    /// Appends the chunk only if it contains at least one letter or digit.
    private static func appendIfSpeakable(_ range: NSRange, from text: NSString, to chunks: inout [SpeechChunk]) {
        let substring = text.substring(with: range)
        guard substring.rangeOfCharacter(from: .alphanumerics) != nil else { return }
        chunks.append(SpeechChunk(range: range, text: substring))
    }
}
