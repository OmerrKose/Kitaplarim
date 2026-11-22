//
//  DocumentFormatting.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import Foundation

enum DocumentFormatting {
    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.unitsStyle = .full
        return formatter
    }()

    static func size(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    static func percent(_ progress: Double) -> String {
        "%\(Int((progress * 100).rounded(.down)))"
    }

    /// Format, size and page count, e.g. "PDF · 2,4 MB · 240 sayfa".
    static func details(of document: ReaderDocument) -> String {
        var parts = [document.format == .pdf ? "PDF" : "TXT", size(document.byteSize)]
        if document.format == .pdf, document.totalUnits > 0 {
            parts.append("\(document.totalUnits) sayfa")
        }
        return parts.joined(separator: " · ")
    }

    /// Page position, e.g. "Sayfa 134/240", for PDFs once their page count is known.
    static func position(of document: ReaderDocument) -> String? {
        guard document.format == .pdf, document.totalUnits > 0 else { return nil }
        return "Sayfa \(document.position + 1)/\(document.totalUnits)"
    }

    /// Percentage, plus the page position for PDFs, e.g. "%55 · Sayfa 134/240".
    static func progressSummary(of document: ReaderDocument) -> String {
        let percentText = percent(document.progress)
        guard let positionText = position(of: document) else { return percentText }
        return "\(percentText) · \(positionText)"
    }

    /// Finished or last-opened time relative to `now`, or "Henüz açılmadı".
    static func status(of document: ReaderDocument, now: Date = .now) -> String {
        if let finishedAt = document.finishedAt {
            return "Bitti · \(relativeFormatter.localizedString(for: finishedAt, relativeTo: now))"
        }
        if let lastOpenedAt = document.lastOpenedAt {
            return "Son açılış: \(relativeFormatter.localizedString(for: lastOpenedAt, relativeTo: now))"
        }
        return "Henüz açılmadı"
    }
}
