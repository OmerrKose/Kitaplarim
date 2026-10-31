//
//  LibrarySyncService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.09.2026.
//

import Foundation
import Network
import Observation
import SwiftData
@Observable
@MainActor
public final class LibrarySyncService {
    public static let shared = LibrarySyncService()
    public static let connectivityRestoredNotification = Notification.Name("LibrarySyncService.connectivityRestored")


    public enum SyncStatus: Equatable {
        case idle
        case syncing
        case offline
        case synced(Date)
        case error(String)

        public var displayText: String {
            switch self {
            case .idle:
                return "Beklemede"
            case .syncing:
                return "Eşitleniyor..."
            case .offline:
                return "Çevrimdışı (Eşitleme Bekliyor)"
            case .synced(let date):
                let formatter = RelativeDateTimeFormatter()
                formatter.unitsStyle = .short
                return "Eşitlendi (\(formatter.localizedString(for: date, relativeTo: Date())))"
            case .error(let msg):
                return "Hata: \(msg)"
            }
        }
    }

    public enum ConnectionIssue: Equatable {
        case wifiOff
        case serverUnreachable

        public var title: String {
            switch self {
            case .wifiOff:
                return "Wi-Fi / İnternet Bağlantısı Kapalı"
            case .serverUnreachable:
                return "Katalog Sunucusuna Ulaşılamıyor"
            }
        }

        public var message: String {
            switch self {
            case .wifiOff:
                return "Wi-Fi'ı Denetim Merkezi veya Ayarlar > Wi-Fi üzerinden açabilirsiniz."
            case .serverUnreachable:
                return "Wi-Fi bağlı ancak katalog sunucusu yanıt vermiyor. Çevrimdışı modda çalışmaya devam edebilirsiniz."
            }
        }
    }

    public var status: SyncStatus = .idle
    public var isOnline: Bool = true
    public var isWiFiConnected: Bool = true
    public var isServerReachable: Bool = true
    public var isCheckingConnection: Bool = false

    // MARK: - Exponential Backoff State
    private static let baseRetryInterval: TimeInterval = 5.0
    private static let maxRetryInterval: TimeInterval = 60.0
    public private(set) var currentRetryInterval: TimeInterval = 5.0
    private var backoffTask: Task<Void, Never>?
    public private(set) var isAppActive: Bool = true

    public var connectionIssue: ConnectionIssue? {
        if !isOnline || !isWiFiConnected {
            return .wifiOff
        }
        if !isServerReachable {
            return .serverUnreachable
        }
        return nil
    }

    public var lastSyncedAt: Date? {
        didSet {
            if let lastSyncedAt {
                UserDefaults.standard.set(lastSyncedAt.timeIntervalSince1970, forKey: "last_synced_at")
            }
        }
    }
    private let monitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.omerkose.kitaplarim.networkMonitor")
    private var isSyncInProgress = false
    private let pendingDeletedKey = "kitaplarim_pending_deleted_ids"
    public var deviceId: String {
        if let existing = UserDefaults.standard.string(forKey: "sync_device_id"), !existing.isEmpty {
            return existing
        }
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: "sync_device_id")
        return newId
    }

    /// Records a deleted book ID to sync soft deletion to the server
    public func recordDeletion(bookId: UUID) {
        var list = pendingDeletedIds
        if !list.contains(bookId.uuidString) {
            list.append(bookId.uuidString)
            UserDefaults.standard.set(list, forKey: pendingDeletedKey)
        }
    }

    private var pendingDeletedIds: [String] {
        UserDefaults.standard.stringArray(forKey: pendingDeletedKey) ?? []
    }

    private func clearPendingDeletions(_ ids: [String]) {
        var current = pendingDeletedIds
        current.removeAll { ids.contains($0) }
        UserDefaults.standard.set(current, forKey: pendingDeletedKey)
    }

    private init() {
        if let savedInterval = UserDefaults.standard.object(forKey: "last_synced_at") as? Double {
            self.lastSyncedAt = Date(timeIntervalSince1970: savedInterval)
            self.status = .synced(Date(timeIntervalSince1970: savedInterval))
        }

        startNetworkMonitoring()
    }

    private func startNetworkMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let reachable = path.status == .satisfied
                #if targetEnvironment(simulator)
                let wifiOn = reachable
                #else
                let wifiOn = reachable && (path.usesInterfaceType(.wifi) || path.usesInterfaceType(.wiredEthernet) || path.usesInterfaceType(.cellular))
                #endif
                let hadIssue = self.connectionIssue != nil
                let becameOnline = (!self.isOnline || !self.isWiFiConnected) && reachable && wifiOn
                self.isOnline = reachable
                self.isWiFiConnected = wifiOn

                self.resetBackoff()
                self.stopBackoffPolling()

                if reachable && wifiOn {
                    // Re-check whenever we came back online OR an issue is still pending;
                    // otherwise the stopped backoff loop above would never restart.
                    if (becameOnline || hadIssue) && self.isAppActive {
                        let issue = await self.checkConnectivityAndServer()
                        if hadIssue && issue == nil {
                            NotificationCenter.default.post(name: Self.connectivityRestoredNotification, object: nil)
                        }
                    }
                } else {
                    self.status = .offline
                    if self.isAppActive {
                        self.startBackoffPollingIfNeeded()
                    }
                }
            }
        }
        monitor.start(queue: monitorQueue)
    }

    /// Actively checks 1) if Wi-Fi/network is on, and 2) if the backend server responds to /health
    @discardableResult
    public func checkConnectivityAndServer(isFromPolling: Bool = false) async -> ConnectionIssue? {
        guard isOnline && isWiFiConnected else {
            self.status = .offline
            if !isFromPolling {
                startBackoffPollingIfNeeded()
            }
            return .wifiOff
        }

        isCheckingConnection = true
        defer { isCheckingConnection = false }

        var healthURL = BackendBookAPI.defaultBaseURL
        healthURL.deleteLastPathComponent() // removes /books
        healthURL.deleteLastPathComponent() // removes /v1
        healthURL.deleteLastPathComponent() // removes /api -> root
        healthURL.appendPathComponent("health")

        var request = URLRequest(url: healthURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 3.0

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                self.isServerReachable = true
                if case .error = self.status {
                    if let last = self.lastSyncedAt {
                        self.status = .synced(last)
                    } else {
                        self.status = .idle
                    }
                } else if self.status == .offline {
                    self.status = .idle
                }
                if !isFromPolling {
                    resetBackoff()
                    stopBackoffPolling()
                }
                return nil
            } else {
                self.isServerReachable = false
                if !isFromPolling {
                    startBackoffPollingIfNeeded()
                }
                return .serverUnreachable
            }
        } catch {
            self.isServerReachable = false
            if !isFromPolling {
                startBackoffPollingIfNeeded()
            }
            return .serverUnreachable
        }
    }

    // MARK: - Backoff & Polling Management
    public func resetBackoff() {
        currentRetryInterval = Self.baseRetryInterval
    }

    public func stopBackoffPolling() {
        backoffTask?.cancel()
        backoffTask = nil
    }

    public func handleSceneActive() {
        isAppActive = true
        resetBackoff()
        stopBackoffPolling()
    }

    public func handleSceneBackground() {
        isAppActive = false
        stopBackoffPolling()
    }

    public func startBackoffPollingIfNeeded() {
        guard isAppActive else { return }
        guard connectionIssue != nil else { return }
        guard backoffTask == nil else { return }

        backoffTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let interval = self.currentRetryInterval
                do {
                    try await Task.sleep(for: .seconds(interval))
                } catch {
                    return
                }

                guard !Task.isCancelled else { return }
                guard self.isAppActive else { return }

                let hadIssue = self.connectionIssue != nil
                let issue = await self.checkConnectivityAndServer(isFromPolling: true)
                guard !Task.isCancelled else { return }

                if issue == nil {
                    self.resetBackoff()
                    self.stopBackoffPolling()
                    if hadIssue {
                        NotificationCenter.default.post(name: Self.connectivityRestoredNotification, object: nil)
                    }
                    return
                } else {
                    // Exponential backoff: 5s, 10s, 20s, 40s, capped at 60s
                    self.currentRetryInterval = min(self.currentRetryInterval * 2, Self.maxRetryInterval)
                }
            }
        }
    }

    @discardableResult
    public func manualRetry() async -> ConnectionIssue? {
        resetBackoff()
        stopBackoffPolling()
        let hadIssue = connectionIssue != nil
        let issue = await checkConnectivityAndServer(isFromPolling: false)
        if hadIssue && issue == nil {
            NotificationCenter.default.post(name: Self.connectivityRestoredNotification, object: nil)
        }
        return issue
    }
    /// Performs sync with the backend. Safe to call anytime; if offline, marks as pending.
    func sync(books: [Book], context: ModelContext? = nil) async {
        guard !isSyncInProgress else { return }

        guard isOnline else {
            self.status = .offline
            #if DEBUG
            print("📴 [LibrarySyncService] Offline. Changes preserved locally in SwiftData.")
            #endif
            return
        }

        isSyncInProgress = true
        self.status = .syncing

        do {
            // Base URL: BackendBookAPI defaults to .../api/v1/books -> replace books with sync
            var syncBaseURL = BackendBookAPI.defaultBaseURL
            syncBaseURL.deleteLastPathComponent() // removes /books -> /api/v1
            let endpointURL = syncBaseURL.appendingPathComponent("sync")

            var request = URLRequest(url: endpointURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 10

            let lastSync = lastSyncedAt
            let booksToSend = books.filter { book in
                guard let lastSync else { return true }
                return book.updatedAt > lastSync
            }
            var changes = booksToSend.map { UserBookSyncDto(from: $0) }
            let tombstoneIds = pendingDeletedIds
            for deletedId in tombstoneIds {
                if let uuid = UUID(uuidString: deletedId) {
                    changes.append(UserBookSyncDto.tombstone(id: uuid))
                }
            }

            let payload = SyncRequestPayload(
                deviceId: deviceId,
                since: lastSyncedAt,
                changes: changes
            )

            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            request.httpBody = try encoder.encode(payload)

            #if DEBUG
            print("🚀 [LibrarySyncService] Syncing \(changes.count) books to \(endpointURL)...")
            #endif

            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw AppError.requestFailed
            }

            guard httpResponse.statusCode == 200 else {
                throw AppError.httpError(httpResponse.statusCode)
            }

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let result = try decoder.decode(SyncResponsePayload.self, from: data)
            if let context, !result.serverChanges.isEmpty {
                reconcileServerChanges(result.serverChanges, books: books, in: context)
            }

            clearPendingDeletions(tombstoneIds)
            self.isServerReachable = true
            self.lastSyncedAt = result.serverTime
            self.status = .synced(Date())
            #if DEBUG
            print("✅ [LibrarySyncService] Sync successful. Server processed \(result.processedCount) books at \(result.serverTime).")
            #endif
        } catch {
            #if DEBUG
            print("⚠️ [LibrarySyncService] Sync failed: \(error.localizedDescription)")
            #endif
            self.isServerReachable = false
            self.status = .error(error.localizedDescription)
            self.startBackoffPollingIfNeeded()
        }
        isSyncInProgress = false
    }

    /// Applies changes received from the server (e.g. from other devices or backend enrichments)
    private func reconcileServerChanges(_ changes: [UserBookSyncDto], books: [Book], in context: ModelContext) {
        let bookMap = Dictionary(uniqueKeysWithValues: books.map { ($0.id.uuidString, $0) })

        for change in changes {
            guard let uuid = UUID(uuidString: change.id) else { continue }

            if let localBook = bookMap[change.id] {
                if change.isDeleted {
                    context.delete(localBook)
                } else {
                    // Update local book properties if server is newer
                    let localUpdated = localBook.updatedAt
                    if change.updatedAt > localUpdated {
                        localBook.title = change.title
                        localBook.authors = change.authors
                        localBook.isbn = change.isbn13 ?? localBook.isbn
                        localBook.currentPage = change.currentPage
                        if let pCount = change.pageCount { localBook.pageCount = pCount }
                        if let status = ReadingStatus(rawValue: change.status) { localBook.status = status }
                        localBook.rating = change.rating
                        localBook.personalNotes = change.personalNotes
                        if let thumb = change.thumbnailURL, let url = URL(string: thumb) {
                            localBook.thumbnailURL = url
                        }
                        localBook.lastReadDate = change.lastReadDate
                        localBook.updatedAt = change.updatedAt
                    }
                }
            } else if !change.isDeleted {
                // Insert new book from server
                let status = ReadingStatus(rawValue: change.status) ?? .wantToRead
                let newBook = Book(
                    id: uuid,
                    title: change.title,
                    authors: change.authors,
                    isbn: change.isbn13,
                    pageCount: change.pageCount,
                    status: status,
                    rating: change.rating,
                    personalNotes: change.personalNotes,
                    currentPage: change.currentPage
                )
                newBook.lastReadDate = change.lastReadDate
                newBook.updatedAt = change.updatedAt
                if let thumb = change.thumbnailURL, let url = URL(string: thumb) {
                    newBook.thumbnailURL = url
                }
                context.insert(newBook)
            }
        }

        try? context.save()
    }
}
