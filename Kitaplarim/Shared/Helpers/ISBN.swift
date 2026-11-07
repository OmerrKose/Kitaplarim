//
//  ISBN.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import Foundation
import SwiftData

enum ISBN {
    /// Cleans the raw ISBN string by removing whitespace, hyphens, and leading '=' or quotes.
    /// Preserves digits and converts 'x' to 'X'. Returns nil if empty.
    nonisolated static func clean(_ raw: String?) -> String? {
        guard let raw else { return nil }
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("=") {
            s = String(s.dropFirst()).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if s.hasPrefix("\"") && s.hasSuffix("\"") && s.count >= 2 {
            s = String(s.dropFirst().dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        var cleaned = ""
        cleaned.reserveCapacity(s.count)
        for c in s {
            if c.isNumber {
                cleaned.append(c)
            } else if c == "X" || c == "x" {
                cleaned.append("X")
            }
        }
        return cleaned.isEmpty ? nil : cleaned
    }

    /// Validates an ISBN-10 checksum (modulo 11 with weights 10 down to 2, final digit or 'X').
    nonisolated static func isValid10(_ raw: String?) -> Bool {
        guard let clean = clean(raw), clean.count == 10 else { return false }
        let chars = Array(clean)
        var sum = 0
        for i in 0..<9 {
            guard let d = chars[i].wholeNumberValue else { return false }
            sum += d * (10 - i)
        }
        let lastChar = chars[9]
        let lastVal: Int
        if lastChar == "X" {
            lastVal = 10
        } else if let d = lastChar.wholeNumberValue {
            lastVal = d
        } else {
            return false
        }
        sum += lastVal
        return sum % 11 == 0
    }

    /// Validates an ISBN-13 checksum (alternating weights 1 and 3, modulo 10).
    nonisolated static func isValid13(_ raw: String?) -> Bool {
        guard let clean = clean(raw), clean.count == 13 else { return false }
        let chars = Array(clean)
        var sum = 0
        for i in 0..<12 {
            guard let d = chars[i].wholeNumberValue else { return false }
            sum += d * (i % 2 == 0 ? 1 : 3)
        }
        guard let checkDigit = chars[12].wholeNumberValue else { return false }
        let check = (10 - (sum % 10)) % 10
        return check == checkDigit
    }

    /// Converts a valid ISBN-10 into a valid ISBN-13 (prefixed by 978 with recalculated checksum).
    nonisolated static func isbn10To13(_ raw: String?) -> String? {
        guard let clean = clean(raw), isValid10(clean) else { return nil }
        let core = "978" + clean.prefix(9)
        let chars = Array(core)
        var sum = 0
        for i in 0..<12 {
            guard let d = chars[i].wholeNumberValue else { return nil }
            sum += d * (i % 2 == 0 ? 1 : 3)
        }
        let check = (10 - (sum % 10)) % 10
        return core + "\(check)"
    }

    /// Normalizes any valid ISBN (10 or 13) to a valid 13-digit string. Returns nil if invalid.
    nonisolated static func normalizeTo13(_ raw: String?) -> String? {
        guard let clean = clean(raw) else { return nil }
        if clean.count == 13 && isValid13(clean) { return clean }
        if clean.count == 10 && isValid10(clean) { return isbn10To13(clean) }
        return nil
    }

    /// Checks if a string is a valid ISBN-10 or ISBN-13.
    nonisolated static func isValid(_ raw: String?) -> Bool {
        guard let clean = clean(raw) else { return false }
        if clean.count == 13 { return isValid13(clean) }
        if clean.count == 10 { return isValid10(clean) }
        return false
    }

    /// Checks if the ISBN has a Turkish publisher prefix (978-975, 978-605, 975, or 605).
    nonisolated static func hasTurkishPrefix(_ raw: String?) -> Bool {
        guard let clean = clean(raw) else { return false }
        return clean.hasPrefix("978975")
            || clean.hasPrefix("978605")
            || clean.hasPrefix("975")
            || clean.hasPrefix("605")
    }

    /// Creates a FetchDescriptor for finding a book with the given ISBN.
    static func fetchDescriptor(for rawIsbn: String) -> FetchDescriptor<Book>? {
        let trimmed = rawIsbn.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        var descriptor = FetchDescriptor<Book>(
            predicate: #Predicate<Book> { book in
                book.isbn == trimmed
            }
        )
        descriptor.fetchLimit = 1
        return descriptor
    }
}
