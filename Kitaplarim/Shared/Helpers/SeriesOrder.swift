//
//  SeriesOrder.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation

public enum SeriesOrder {
    /// Compares two series volume strings with natural sort order.
    /// Supports integers, decimals ("2.5" or "2,5"), and text labels ("Kitap 2" vs "Kitap 10").
    /// Books with numbers appear before books without numbers when sorted ascending.
    public static func compareVolumeNumbers(_ a: String?, _ b: String?) -> ComparisonResult {
        let trimA = a?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimB = b?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if trimA.isEmpty && trimB.isEmpty { return .orderedSame }
        if trimA.isEmpty { return .orderedDescending } // non-empty numbers come first
        if trimB.isEmpty { return .orderedAscending }

        let normA = trimA.replacingOccurrences(of: ",", with: ".")
        let normB = trimB.replacingOccurrences(of: ",", with: ".")

        // If both are valid pure double numbers, compare numerically first
        if let dA = Double(normA), let dB = Double(normB) {
            if dA < dB { return .orderedAscending }
            if dA > dB { return .orderedDescending }
            return .orderedSame
        }

        // Natural sort with numeric flag: "2" < "10", "Kitap 2" < "Kitap 10"
        return normA.compare(normB, options: [.numeric, .caseInsensitive])
    }

    /// Convenience boolean predicate for volume number ordering.
    public static func isVolumeOrderedBefore(_ a: String?, _ b: String?) -> Bool {
        compareVolumeNumbers(a, b) == .orderedAscending
    }

    /// Compares two books by their series and volume number, then by title.
    /// Books belonging to a series are placed before books without a series.
    static func compareBooks(_ a: Book, _ b: Book) -> ComparisonResult {
        let seriesA = a.series?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let seriesB = b.series?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        let hasSeriesA = !seriesA.isEmpty
        let hasSeriesB = !seriesB.isEmpty

        if hasSeriesA && !hasSeriesB { return .orderedAscending }
        if !hasSeriesA && hasSeriesB { return .orderedDescending }

        if hasSeriesA && hasSeriesB {
            let seriesComparison = seriesA.localizedCaseInsensitiveCompare(seriesB)
            if seriesComparison != .orderedSame {
                return seriesComparison
            }
            let volumeComparison = compareVolumeNumbers(a.seriesNumber, b.seriesNumber)
            if volumeComparison != .orderedSame {
                return volumeComparison
            }
        }

        return a.title.localizedCaseInsensitiveCompare(b.title)
    }

    /// Convenience boolean predicate for book series ordering.
    static func areBooksOrderedBefore(_ a: Book, _ b: Book) -> Bool {
        compareBooks(a, b) == .orderedAscending
    }

    /// Formats a series title and volume into Turkish display text.
    /// e.g. ("Yüzüklerin Efendisi", "2") -> "Yüzüklerin Efendisi · 2. kitap"
    /// e.g. ("Dune", nil) -> "Dune"
    public static func formatDisplay(series: String, seriesNumber: String?) -> String {
        let cleanSeries = series.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let label = formatVolumeLabel(seriesNumber) else {
            return cleanSeries
        }
        return "\(cleanSeries) · \(label)"
    }

    /// Formats volume number into Turkish label (e.g. "2" -> "2. kitap", "2.5" -> "2.5. kitap").
    public static func formatVolumeLabel(_ seriesNumber: String?) -> String? {
        guard let raw = seriesNumber?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        let lower = raw.lowercased()
        if lower.contains("kitap") || lower.contains("cilt") || lower.contains("vol") || lower.contains("bölüm") {
            return raw
        }
        return "\(raw). kitap"
    }
}
