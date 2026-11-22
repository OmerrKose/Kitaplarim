//
//  ReaderDocument.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import Foundation
import SwiftData

nonisolated enum ReaderDocumentFormat: String, Codable, CaseIterable, Sendable {
    case pdf
    case text
}

@Model
final class ReaderDocument {
    var id: UUID
    var title: String
    /// File name inside `ReaderDocument.storageDirectory` (not a full path, so it survives container moves).
    var fileName: String
    var formatRaw: String
    var byteSize: Int64
    /// SHA-256 of the file contents (hex), used to detect re-imports of the same file.
    var contentHash: String
    var addedAt: Date
    var lastOpenedAt: Date?
    var finishedAt: Date?
    /// PDF: zero-based page index. Text: UTF-16 offset of the first visible character.
    var position: Int
    /// PDF: page count. Text: UTF-16 length of the decoded text. 0 until first opened.
    var totalUnits: Int
    /// Where text-to-speech resumes, as a UTF-16 offset in the current unit (page text for PDF, whole text otherwise).
    var speechOffset: Int
    /// Reading progress 0...1, derived from `position` / `totalUnits`.
    var progress: Double

    init(
        id: UUID = UUID(),
        title: String,
        fileName: String,
        format: ReaderDocumentFormat,
        byteSize: Int64,
        contentHash: String,
        addedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.fileName = fileName
        self.formatRaw = format.rawValue
        self.byteSize = byteSize
        self.contentHash = contentHash
        self.addedAt = addedAt
        self.lastOpenedAt = nil
        self.finishedAt = nil
        self.position = 0
        self.totalUnits = 0
        self.speechOffset = 0
        self.progress = 0
    }

    /// Decoded `formatRaw`, falling back to `.text` for unknown values.
    var format: ReaderDocumentFormat {
        ReaderDocumentFormat(rawValue: formatRaw) ?? .text
    }

    var isFinished: Bool { finishedAt != nil }

    /// Folder (inside Documents, so it is visible in the Files app under "Kitaplarım") holding the files.
    nonisolated static var storageDirectory: URL {
        URL.documentsDirectory.appending(path: "Dosyalarım", directoryHint: .isDirectory)
    }

    var fileURL: URL {
        Self.storageDirectory.appending(path: fileName, directoryHint: .notDirectory)
    }

    /// Records the reader's position and recomputes progress. Reaching the last page / end of text
    /// marks the document finished; moving back does not un-finish it (use `setFinished(false)`).
    func updatePosition(_ newPosition: Int, total: Int, now: Date = .now) {
        guard total > 0 else { return }
        totalUnits = total
        position = min(max(newPosition, 0), total - 1)
        switch format {
        case .pdf:
            progress = Double(position + 1) / Double(total)
        case .text:
            progress = Double(position) / Double(total)
        }
        if position >= total - 1 || progress >= 0.995 {
            progress = 1
            if finishedAt == nil { finishedAt = now }
        }
    }

    /// Marks the document finished, or un-finishes it and restores progress from the current position.
    func setFinished(_ finished: Bool, now: Date = .now) {
        if finished {
            finishedAt = finishedAt ?? now
            progress = 1
        } else {
            finishedAt = nil
            if totalUnits > 0 {
                progress = format == .pdf
                    ? Double(position + 1) / Double(totalUnits)
                    : Double(position) / Double(totalUnits)
            }
        }
    }

    /// Clears position, speech offset, progress and the finished date.
    func resetProgress() {
        position = 0
        speechOffset = 0
        progress = 0
        finishedAt = nil
    }
}
