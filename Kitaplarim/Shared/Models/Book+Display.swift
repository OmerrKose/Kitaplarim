//
//  Book+Display.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import Foundation

extension Book {
    /// Compact duration text representing how long the book has been loaned out (e.g. "12 gündür")
    var daysLoanedText: String? {
        guard let loanedAt else { return nil }
        let calendar = Calendar.current
        let start1 = calendar.startOfDay(for: loanedAt)
        let start2 = calendar.startOfDay(for: Date())
        let days = max(0, calendar.dateComponents([.day], from: start1, to: start2).day ?? 0)
        return "\(days) gündür"
    }

    /// Formatted borrower name with Turkish locative apostrophe suffix (e.g. "Ali'de", "Ahmet'te")
    var loanBorrowerDisplayText: String? {
        guard let borrower = loanedTo?.trimmingCharacters(in: .whitespacesAndNewlines), !borrower.isEmpty else {
            return nil
        }
        return "\(borrower)\(TurkishLocativeSuffix.suffix(for: borrower))"
    }

    /// Estimated remaining reading time formatted (e.g. "2 sa 15 dk")
    var estimatedRemainingReadingTimeText: String? {
        guard let total = pageCount, let current = currentPage, total > current,
              let pace = averageMinutesPerPage else { return nil }
        let remainingPages = total - current
        let totalMinutes = Int(Double(remainingPages) * pace)
        guard totalMinutes > 0 else { return nil }
        if totalMinutes >= 60 {
            let hours = totalMinutes / 60
            let mins = totalMinutes % 60
            return "\(hours) sa \(mins) dk"
        } else {
            return "\(totalMinutes) dk"
        }
    }
}

private enum TurkishLocativeSuffix {
    /// true = front vowel (e/i/ö/ü → "e"), false = back vowel (a/ı/o/u → "a")
    static let vowelIsFront: [Character: Bool] = [
        "e": true, "i": true, "ö": true, "ü": true, "E": true, "İ": true, "Ö": true, "Ü": true,
        "a": false, "ı": false, "o": false, "u": false, "A": false, "I": false, "O": false, "U": false
    ]
    static let hardConsonants: Set<Character> = ["f", "s", "t", "k", "ç", "ş", "h", "p", "F", "S", "T", "K", "Ç", "Ş", "H", "P"]

    /// Apostrophe plus 'de/'da/'te/'ta following vowel harmony and consonant hardening of the word's ending.
    static func suffix(for word: String) -> String {
        let isFront = word.reversed().lazy.compactMap { vowelIsFront[$0] }.first ?? true
        let dOrT = word.last.map { hardConsonants.contains($0) } == true ? "t" : "d"
        let eOrA = isFront ? "e" : "a"
        return "'\(dOrT)\(eOrA)"
    }
}
