//
//  LibrarySyncDeleteAllTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 20.12.2026.
//

import Foundation
import SwiftData
import XCTest
@testable import Kitaplarim

private final class MockSyncURLProtocol: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    private nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    static func setHandler(_ newHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?) {
        lock.lock()
        handler = newHandler
        lock.unlock()
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lock.lock()
        let currentHandler = Self.handler
        Self.lock.unlock()

        guard let currentHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        do {
            let (response, data) = try currentHandler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

@MainActor
final class LibrarySyncDeleteAllTests: XCTestCase {

    private var suiteName: String!
    private var defaults: UserDefaults!
    private var container: ModelContainer!
    private var context: ModelContext!
    private var syncURL: URL!
    private var healthURL: URL!

    override func setUpWithError() throws {
        suiteName = "test.library.sync.delete.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let schema = Schema([
            Book.self,
            LibraryList.self,
            ReadingSession.self,
            DailyReadingLog.self,
            ReaderDocument.self,
            BadgeUnlock.self,
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [config])
        context = ModelContext(container)

        syncURL = URL(string: "https://mock.kitaplarim.local/api/v1/sync")!
        healthURL = URL(string: "https://mock.kitaplarim.local/health")!
    }

    override func tearDownWithError() throws {
        MockSyncURLProtocol.setHandler(nil)
        defaults.removePersistentDomain(forName: suiteName)
        container = nil
        context = nil
    }

    private func makeMockSyncClient() -> SyncClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockSyncURLProtocol.self]
        let session = URLSession(configuration: config)
        return SyncClient(session: session, syncURL: syncURL, healthURL: healthURL)
    }

    private func makeService(client: SyncClient) -> LibrarySyncService {
        let monitor = ConnectivityMonitor(syncClient: client)
        monitor.isOnline = true
        monitor.isWiFiConnected = true
        return LibrarySyncService(connectivityMonitor: monitor, syncClient: client, userDefaults: defaults)
    }

    private func seedLibraryData(includeDocument: Bool = true) throws {
        let book = Book(title: "Kürk Mantolu Madonna", authors: ["Sabahattin Ali"])
        let list = LibraryList(name: "Klasikler")
        let session = ReadingSession(durationSeconds: 600, startPage: 1, endPage: 20, book: book)
        let log = DailyReadingLog(day: Date(), pagesRead: 20, minutesRead: 10)
        context.insert(book)
        context.insert(list)
        context.insert(session)
        context.insert(log)
        if includeDocument {
            let doc = ReaderDocument(title: "Notlar", fileName: "notlar", format: .pdf, byteSize: 1024, contentHash: "abc")
            context.insert(doc)
        }
        try context.save()
    }

    // (a) Sunucu başarısız -> yerel veri ve lastSyncedAt değişmez
    func test_deleteAllData_whenServerFails_preservesLocalDataAndLastSyncedAt() async throws {
        try seedLibraryData()
        let initialSyncDate = Date(timeIntervalSince1970: 1_700_000_000)

        let client = makeMockSyncClient()
        let service = makeService(client: client)
        service.lastSyncedAt = initialSyncDate
        let pendingId = UUID()
        service.recordDeletion(bookId: pendingId)

        MockSyncURLProtocol.setHandler { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 503, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        do {
            _ = try await service.deleteAllData(context: context)
            XCTFail("Expected deleteAllData to throw when server returns 503")
        } catch {
            // Expected
        }

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Book>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<LibraryList>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ReadingSession>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<DailyReadingLog>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ReaderDocument>()), 1)
        XCTAssertEqual(service.lastSyncedAt, initialSyncDate)
        XCTAssertEqual(service.pendingDeletedIds, [pendingId.uuidString])
    }

    // (b) Başarılı -> yerel modeller boş, belgeler korunur, tombstone yok, lastSyncedAt == serverTime, sonraki sync boş yükleme yapar
    func test_deleteAllData_whenServerSucceeds_clearsLocalDataSetsServerTimeAndNextSyncUploadsEmpty() async throws {
        try seedLibraryData(includeDocument: true)

        let client = makeMockSyncClient()
        let service = makeService(client: client)
        service.recordDeletion(bookId: UUID())

        let expectedServerTimeString = "2026-12-20T18:00:00Z"
        let expectedServerTime = ISO8601DateFormatter().date(from: expectedServerTimeString)!
        let nextServerTimeString = "2026-12-20T18:01:00Z"

        let captureLock = NSLock()
        nonisolated(unsafe) var capturedSyncPayloads: [SyncRequestPayload] = []

        MockSyncURLProtocol.setHandler { request in
            let url = request.url!
            if request.httpMethod == "DELETE" {
                let json = """
                {"deletedCount": 1, "serverTime": "\(expectedServerTimeString)"}
                """.data(using: .utf8)!
                let res = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (res, json)
            }

            if request.httpMethod == "POST", url.path.hasSuffix("/api/v1/sync") {
                let bodyData = Self.readBody(from: request)
                if let bodyData,
                   let decoded = try? JSONCoders.iso8601Decoder.decode(SyncRequestPayload.self, from: bodyData) {
                    captureLock.lock()
                    capturedSyncPayloads.append(decoded)
                    captureLock.unlock()
                }
                let json = """
                {"serverTime": "\(nextServerTimeString)", "processedCount": 0, "serverChanges": []}
                """.data(using: .utf8)!
                let res = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (res, json)
            }

            let res = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (res, Data())
        }

        let deletedCount = try await service.deleteAllData(context: context)
        XCTAssertEqual(deletedCount, 1)

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Book>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<LibraryList>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ReadingSession>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<DailyReadingLog>()), 0)
        // ReaderDocument must remain untouched
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ReaderDocument>()), 1)

        XCTAssertTrue(service.pendingDeletedIds.isEmpty)
        XCTAssertEqual(service.lastSyncedAt, expectedServerTime)

        // Next sync must upload zero changes (nothing re-uploaded, no tombstones)
        await service.sync(context: context)

        let payloads = captureLock.withLock { capturedSyncPayloads }

        XCTAssertEqual(payloads.count, 1)
        XCTAssertTrue(payloads[0].changes.isEmpty)
    }

    // (c) Silme süren eşitlemeyi bekler
    func test_deleteAllData_waitsForInFlightSyncBeforeCallingDelete() async throws {
        try seedLibraryData(includeDocument: false)

        let client = makeMockSyncClient()
        let service = makeService(client: client)

        let eventsLock = NSLock()
        nonisolated(unsafe) var events: [String] = []
        let syncStarted = XCTestExpectation(description: "sync request started")

        MockSyncURLProtocol.setHandler { request in
            let url = request.url!
            if request.httpMethod == "POST", url.path.hasSuffix("/api/v1/sync") {
                eventsLock.lock()
                events.append("sync_start")
                eventsLock.unlock()
                syncStarted.fulfill()

                // Simulate slow in-flight sync
                Thread.sleep(forTimeInterval: 0.25)

                eventsLock.lock()
                events.append("sync_end")
                eventsLock.unlock()

                let json = """
                {"serverTime": "2026-12-20T18:00:00Z", "processedCount": 1, "serverChanges": []}
                """.data(using: .utf8)!
                let res = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (res, json)
            }

            if request.httpMethod == "DELETE" {
                eventsLock.lock()
                events.append("delete_start")
                eventsLock.unlock()

                let json = """
                {"deletedCount": 1, "serverTime": "2026-12-20T18:00:05Z"}
                """.data(using: .utf8)!
                let res = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (res, json)
            }

            let res = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (res, Data())
        }

        let syncTask = Task {
            await service.sync(context: context)
        }

        await fulfillment(of: [syncStarted], timeout: 2.0)

        let deleteCount = try await service.deleteAllData(context: context)
        await syncTask.value

        XCTAssertEqual(deleteCount, 1)

        let recorded = eventsLock.withLock { events }

        XCTAssertEqual(recorded, ["sync_start", "sync_end", "delete_start"])
    }

    // (d) Sunucu başarılı ama yerel temizlik hata verirse: lastSyncedAt == serverTime kaydedilir ve localPurgeFailed fırlatılır
    func test_deleteAllData_whenLocalPurgeFails_persistsServerTimeAndThrowsLocalPurgeFailed() async throws {
        try seedLibraryData(includeDocument: false)

        let client = makeMockSyncClient()
        let service = makeService(client: client)
        service.recordDeletion(bookId: UUID())

        let expectedServerTimeString = "2026-12-20T19:30:00Z"
        let expectedServerTime = ISO8601DateFormatter().date(from: expectedServerTimeString)!

        MockSyncURLProtocol.setHandler { request in
            let json = """
            {"deletedCount": 1, "serverTime": "\(expectedServerTimeString)"}
            """.data(using: .utf8)!
            let res = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (res, json)
        }

        struct SimulatedSaveError: Error {}

        do {
            _ = try await service.deleteAllData(context: context) {
                throw SimulatedSaveError()
            }
            XCTFail("Expected DeleteAllDataError.localPurgeFailed")
        } catch LibrarySyncService.DeleteAllDataError.localPurgeFailed {
            // Expected
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }

        XCTAssertEqual(service.lastSyncedAt, expectedServerTime)
        XCTAssertTrue(service.pendingDeletedIds.isEmpty)
    }

    private nonisolated static func readBody(from request: URLRequest) -> Data? {
        if let body = request.httpBody {
            return body
        }
        guard let stream = request.httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufferSize = 4096
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let read = stream.read(buffer, maxLength: bufferSize)
            if read > 0 {
                data.append(buffer, count: read)
            } else {
                break
            }
        }
        return data
    }
}
