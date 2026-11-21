//
//  ReaderDocumentStore.swift
//  Kitaplarim
//
//  Keeps the "Dosyalarım" folder and the ReaderDocument models in step: imports, deletes,
//  and reconciles files the user added or removed through the Files app.
//

import Foundation
import SwiftData

struct ReaderDocumentImportResult {
    let document: ReaderDocument
    /// The same content was imported before; `document` is the existing one.
    let wasAlreadyImported: Bool
}

struct ReaderDocumentStore {
    let directory: URL

    init(directory: URL = ReaderDocument.storageDirectory) {
        self.directory = directory
    }

    func url(for document: ReaderDocument) -> URL {
        directory.appending(path: document.fileName, directoryHint: .notDirectory)
    }

    /// Whether `url` already lives in our storage folder (e.g. the user tapped one of our files in the Files app).
    func contains(_ url: URL) -> Bool {
        url.deletingLastPathComponent().resolvingSymlinksInPath().standardizedFileURL.path
            == directory.resolvingSymlinksInPath().standardizedFileURL.path
    }

    func importFile(from source: URL, context: ModelContext) async throws -> ReaderDocumentImportResult {
        let accessing = source.startAccessingSecurityScopedResource()
        defer { if accessing { source.stopAccessingSecurityScopedResource() } }

        let directory = self.directory
        let staged = try await Task.detached(priority: .userInitiated) {
            try ReaderDocumentFileOperations.stage(source, into: directory)
        }.value

        let hash = staged.contentHash
        let duplicates = try context.fetch(FetchDescriptor<ReaderDocument>(predicate: #Predicate { $0.contentHash == hash }))
        if let existing = duplicates.first {
            try? FileManager.default.removeItem(at: staged.stagedURL)
            return ReaderDocumentImportResult(document: existing, wasAlreadyImported: true)
        }

        let fileName = ReaderDocumentFileOperations.uniqueFileName(for: staged.originalFileName, in: directory)
        do {
            try FileManager.default.moveItem(at: staged.stagedURL, to: directory.appending(path: fileName, directoryHint: .notDirectory))
        } catch {
            try? FileManager.default.removeItem(at: staged.stagedURL)
            throw ReaderDocumentImportError.unreadable(fileName: staged.originalFileName)
        }

        let document = ReaderDocument(
            title: ReaderDocumentFileOperations.title(forFileName: staged.originalFileName),
            fileName: fileName,
            format: staged.format,
            byteSize: staged.byteSize,
            contentHash: staged.contentHash
        )
        context.insert(document)
        try? context.save()
        return ReaderDocumentImportResult(document: document, wasAlreadyImported: false)
    }

    /// Handles a file handed over by another app or the Files app ("Kitaplarım ile aç").
    /// Files already in our folder are just located; anything else is imported.
    func openExternalFile(_ url: URL, context: ModelContext) async throws -> ReaderDocument {
        if contains(url) {
            await reconcile(context: context)
            let fileName = url.lastPathComponent
            if let document = try context.fetch(FetchDescriptor<ReaderDocument>(predicate: #Predicate { $0.fileName == fileName })).first {
                return document
            }
            throw ReaderDocumentImportError.unreadable(fileName: fileName)
        }
        let result = try await importFile(from: url, context: context)
        // Non-in-place opens arrive as copies in Documents/Inbox; ours is in Dosyalarım now.
        if url.deletingLastPathComponent().lastPathComponent == "Inbox" {
            try? FileManager.default.removeItem(at: url)
        }
        return result.document
    }

    /// Adds documents for files dropped into the folder from the Files app and removes documents
    /// whose files were deleted there. File existence is re-checked on the main actor right before
    /// mutating, so an import finishing during the background scan is never mistaken for a missing file.
    func reconcile(context: ModelContext) async {
        let knownFileNames = Set(((try? context.fetch(FetchDescriptor<ReaderDocument>())) ?? []).map(\.fileName))
        let directory = self.directory
        let unknownFiles = await Task.detached(priority: .utility) {
            ReaderDocumentFileOperations.scanUnknownFiles(in: directory, knownFileNames: knownFileNames)
        }.value

        let documents = (try? context.fetch(FetchDescriptor<ReaderDocument>())) ?? []
        var changed = false
        for document in documents where !FileManager.default.fileExists(atPath: url(for: document).path) {
            context.delete(document)
            changed = true
        }

        let currentFileNames = Set(documents.map(\.fileName))
        for file in unknownFiles where !currentFileNames.contains(file.fileName) {
            context.insert(ReaderDocument(
                title: ReaderDocumentFileOperations.title(forFileName: file.fileName),
                fileName: file.fileName,
                format: file.format,
                byteSize: file.byteSize,
                contentHash: file.contentHash
            ))
            changed = true
        }
        if changed { try? context.save() }
    }

    func delete(_ document: ReaderDocument, context: ModelContext) {
        try? FileManager.default.removeItem(at: url(for: document))
        context.delete(document)
        try? context.save()
    }

    /// Only the display title changes; the file name stays stable so Files-app links keep working.
    func rename(_ document: ReaderDocument, to newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        document.title = trimmed
    }

    static func totalStorageBytes(_ documents: [ReaderDocument]) -> Int64 {
        documents.reduce(0) { $0 + $1.byteSize }
    }
}
