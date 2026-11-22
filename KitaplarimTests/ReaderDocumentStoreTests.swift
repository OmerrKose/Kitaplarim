//
//  ReaderDocumentStoreTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 21.11.2026.
//

import SwiftData
import XCTest
@testable import Kitaplarim

@MainActor
final class ReaderDocumentStoreTests: XCTestCase {
    private var root: URL!
    private var storage: URL!
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }
    private var store: ReaderDocumentStore { ReaderDocumentStore(directory: storage) }

    override func setUp() async throws {
        root = FileManager.default.temporaryDirectory.appending(path: "ReaderDocumentStoreTests-\(UUID().uuidString)")
        storage = root.appending(path: "Dosyalarım")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        container = try ModelContainer(
            for: ReaderDocument.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: root)
        container = nil
    }

    /// Writes `contents` to a file named `name` in a fresh folder outside storage.
    private func makeSourceFile(_ name: String, contents: String) throws -> URL {
        let folder = root.appending(path: "source-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: name)
        try Data(contents.utf8).write(to: url)
        return url
    }

    /// Fetches every stored `ReaderDocument`.
    private func allDocuments() throws -> [ReaderDocument] {
        try context.fetch(FetchDescriptor<ReaderDocument>())
    }

    func test_importFile_copiesIntoStorageAndRecordsMetadata() async throws {
        let source = try makeSourceFile("Tutunamayanlar.txt", contents: "Merhaba dünya")

        let result = try await store.importFile(from: source, context: context)

        XCTAssertFalse(result.wasAlreadyImported)
        let document = result.document
        XCTAssertEqual(document.title, "Tutunamayanlar")
        XCTAssertEqual(document.fileName, "Tutunamayanlar.txt")
        XCTAssertEqual(document.format, .text)
        XCTAssertEqual(document.byteSize, Int64("Merhaba dünya".utf8.count))
        XCTAssertEqual(document.contentHash.count, 64)
        XCTAssertEqual(try String(contentsOf: store.url(for: document), encoding: .utf8), "Merhaba dünya")
        XCTAssertTrue(FileManager.default.fileExists(atPath: source.path), "the user's original file must stay untouched")
    }

    func test_importFile_sameContentTwice_returnsExistingDocumentWithoutCopy() async throws {
        let first = try await store.importFile(from: makeSourceFile("a.txt", contents: "aynı içerik"), context: context)
        let second = try await store.importFile(from: makeSourceFile("b.txt", contents: "aynı içerik"), context: context)

        XCTAssertTrue(second.wasAlreadyImported)
        XCTAssertEqual(second.document.id, first.document.id)
        XCTAssertEqual(try allDocuments().count, 1)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: storage.path), ["a.txt"])
    }

    func test_importFile_nameTaken_appendsCounter() async throws {
        _ = try await store.importFile(from: makeSourceFile("Not.txt", contents: "bir"), context: context)
        let second = try await store.importFile(from: makeSourceFile("Not.txt", contents: "iki"), context: context)
        let third = try await store.importFile(from: makeSourceFile("Not.txt", contents: "üç"), context: context)

        XCTAssertEqual(second.document.fileName, "Not (2).txt")
        XCTAssertEqual(third.document.fileName, "Not (3).txt")
        XCTAssertEqual(third.document.title, "Not")
    }

    func test_importFile_unsupportedType_throwsAndLeavesNothingBehind() async throws {
        let source = try makeSourceFile("kapak.png", contents: "not really a png")

        do {
            _ = try await store.importFile(from: source, context: context)
            XCTFail("expected unsupportedFormat")
        } catch let error as ReaderDocumentImportError {
            XCTAssertEqual(error, .unsupportedFormat(fileName: "kapak.png"))
        }
        XCTAssertTrue(try allDocuments().isEmpty)
        let leftovers = (try? FileManager.default.contentsOfDirectory(atPath: storage.path)) ?? []
        XCTAssertTrue(leftovers.isEmpty)
    }

    func test_reconcile_addsFilesDroppedIntoFolderAndRemovesDeletedOnes() async throws {
        let kept = try await store.importFile(from: makeSourceFile("kalan.txt", contents: "kalan"), context: context).document
        let removed = try await store.importFile(from: makeSourceFile("silinen.txt", contents: "silinen"), context: context).document
        try FileManager.default.removeItem(at: store.url(for: removed))
        try Data("Dosyalar uygulamasından".utf8).write(to: storage.appending(path: "Yeni Kitap.txt"))
        try Data("ignored".utf8).write(to: storage.appending(path: ".gizli.txt"))
        try Data("ignored".utf8).write(to: storage.appending(path: "resim.png"))

        await store.reconcile(context: context)

        let documents = try allDocuments()
        XCTAssertEqual(Set(documents.map(\.fileName)), ["kalan.txt", "Yeni Kitap.txt"])
        XCTAssertTrue(documents.contains { $0.id == kept.id })
        XCTAssertEqual(documents.first { $0.fileName == "Yeni Kitap.txt" }?.title, "Yeni Kitap")
    }

    func test_openExternalFile_fileAlreadyInStorage_returnsItsDocument() async throws {
        let imported = try await store.importFile(from: makeSourceFile("Roman.txt", contents: "roman"), context: context).document

        let opened = try await store.openExternalFile(store.url(for: imported), context: context)

        XCTAssertEqual(opened.id, imported.id)
        XCTAssertEqual(try allDocuments().count, 1)
    }

    func test_delete_removesFileAndModel() async throws {
        let document = try await store.importFile(from: makeSourceFile("x.txt", contents: "x"), context: context).document
        let url = store.url(for: document)

        store.delete(document, context: context)

        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        XCTAssertTrue(try allDocuments().isEmpty)
    }
}
