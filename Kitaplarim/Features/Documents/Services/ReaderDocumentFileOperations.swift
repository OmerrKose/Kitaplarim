//
//  ReaderDocumentFileOperations.swift
//  Kitaplarim
//
//  Blocking file work for reader documents (format detection, hashing, copying).
//  Everything here is nonisolated and meant to run on a background task.
//

import CryptoKit
import Foundation
import UniformTypeIdentifiers

nonisolated enum ReaderDocumentImportError: LocalizedError, Equatable {
    case unsupportedFormat(fileName: String)
    case unreadable(fileName: String)

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat(let fileName):
            return "\"\(fileName)\" desteklenmiyor. Şimdilik PDF ve düz metin (TXT) dosyaları açılabiliyor."
        case .unreadable(let fileName):
            return "\"\(fileName)\" okunamadı. Dosya başka bir uygulamada açık ya da silinmiş olabilir."
        }
    }
}

/// A file copied into the storage folder under a temporary (hidden) name, waiting to be
/// either kept under its final name or discarded as a duplicate.
nonisolated struct StagedReaderFile: Sendable {
    let stagedURL: URL
    let originalFileName: String
    let format: ReaderDocumentFormat
    let byteSize: Int64
    let contentHash: String
}

/// Metadata of a file found in the storage folder that no document points to yet.
nonisolated struct ScannedReaderFile: Sendable {
    let fileName: String
    let format: ReaderDocumentFormat
    let byteSize: Int64
    let contentHash: String
}

nonisolated enum ReaderDocumentFileOperations {
    /// Prefix of in-flight import copies; reconcile ignores them because they start with a dot.
    static let stagingPrefix = ".import-"

    static func format(of url: URL) -> ReaderDocumentFormat? {
        guard let type = UTType(filenameExtension: url.pathExtension) else { return nil }
        if type.conforms(to: .pdf) { return .pdf }
        if type.conforms(to: .plainText) { return .text }
        return nil
    }

    /// Streams the file through SHA-256 so large PDFs are never loaded into memory at once.
    static func sha256Hex(of url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    static func byteSize(of url: URL) -> Int64 {
        let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        return Int64(size ?? 0)
    }

    /// Copies `source` into `directory` under a hidden staging name. The read is coordinated so
    /// iCloud Drive / other providers' files are downloaded and not modified mid-copy.
    static func stage(_ source: URL, into directory: URL) throws -> StagedReaderFile {
        let fileName = source.lastPathComponent
        guard let format = format(of: source) else {
            throw ReaderDocumentImportError.unsupportedFormat(fileName: fileName)
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let stagedURL = directory.appending(path: stagingPrefix + UUID().uuidString, directoryHint: .notDirectory)

        var coordinationError: NSError?
        var copyError: Error?
        NSFileCoordinator().coordinate(readingItemAt: source, options: .withoutChanges, error: &coordinationError) { readableURL in
            do {
                try FileManager.default.copyItem(at: readableURL, to: stagedURL)
            } catch {
                copyError = error
            }
        }
        guard coordinationError == nil, copyError == nil else {
            try? FileManager.default.removeItem(at: stagedURL)
            throw ReaderDocumentImportError.unreadable(fileName: fileName)
        }

        do {
            return StagedReaderFile(
                stagedURL: stagedURL,
                originalFileName: fileName,
                format: format,
                byteSize: byteSize(of: stagedURL),
                contentHash: try sha256Hex(of: stagedURL)
            )
        } catch {
            try? FileManager.default.removeItem(at: stagedURL)
            throw ReaderDocumentImportError.unreadable(fileName: fileName)
        }
    }

    /// "Kitap.pdf" → "Kitap (2).pdf" → "Kitap (3).pdf" … until the name is free in `directory`.
    static func uniqueFileName(for fileName: String, in directory: URL) -> String {
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: directory.appending(path: fileName).path) else { return fileName }
        let base = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        var counter = 2
        while true {
            let candidate = ext.isEmpty ? "\(base) (\(counter))" : "\(base) (\(counter)).\(ext)"
            if !fileManager.fileExists(atPath: directory.appending(path: candidate).path) {
                return candidate
            }
            counter += 1
        }
    }

    /// Supported, visible files in `directory` whose names are not in `knownFileNames`.
    static func scanUnknownFiles(in directory: URL, knownFileNames: Set<String>) -> [ScannedReaderFile] {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        )) ?? []
        return urls.compactMap { url in
            let fileName = url.lastPathComponent
            guard !knownFileNames.contains(fileName),
                  (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
                  let format = format(of: url),
                  let hash = try? sha256Hex(of: url) else { return nil }
            return ScannedReaderFile(fileName: fileName, format: format, byteSize: byteSize(of: url), contentHash: hash)
        }
    }

    static func title(forFileName fileName: String) -> String {
        let title = (fileName as NSString).deletingPathExtension
        return title.isEmpty ? fileName : title
    }
}
