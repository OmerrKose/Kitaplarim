//
//  LibrarySyncService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.09.2026.
//

import Foundation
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
                return "Eşitlendi (\(Self.relativeFormatter.localizedString(for: date, relativeTo: Date())))"
            case .error(let msg):
                return "Hata: \(msg)"
            }
        }

        private static let relativeFormatter: RelativeDateTimeFormatter = {
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .short
            return formatter
        }()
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

    // MARK: - Persistent Sync Failure Tracking
    public private(set) var consecutiveSyncFailures: Int = 0
    public private(set) var firstFailingSyncAt: Date?

    /// Surfaces a calm warning strip on the home screen when sync fails repeatedly
    /// (3+ consecutive failures or failing for 24+ hours) while the server is reachable.
    public var hasPersistentSyncFailure: Bool {
        if consecutiveSyncFailures >= 3 { return true }
        if let first = firstFailingSyncAt, Date().timeIntervalSince(first) >= 86_400 {
            return true
        }
        return false
    }

    // MARK: - Delegated Connectivity Properties
    public var isOnline: Bool { connectivityMonitor.isOnline }
    public var isCheckingConnection: Bool { connectivityMonitor.isCheckingConnection }
    public var connectionIssue: ConnectionIssue? { connectivityMonitor.connectionIssue }

    public var lastSyncedAt: Date? {
        didSet {
            if let lastSyncedAt {
                UserDefaults.standard.set(lastSyncedAt.timeIntervalSince1970, forKey: "last_synced_at")
            }
        }
    }

    public var deviceId: String {
        if let existing = UserDefaults.standard.string(forKey: "sync_device_id"), !existing.isEmpty {
            return existing
        }
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: "sync_device_id")
        return newId
    }

    private let connectivityMonitor: ConnectivityMonitor
    private let syncClient: SyncClient
    private var isSyncInProgress = false
    private let pendingDeletedKey = "kitaplarim_pending_deleted_ids"
    private let consecutiveFailuresKey = "sync_consecutive_failures"
    private let firstFailureAtKey = "sync_first_failure_at"

    public init(
        connectivityMonitor: ConnectivityMonitor? = nil,
        syncClient: SyncClient? = nil
    ) {
        self.connectivityMonitor = connectivityMonitor ?? .shared
        self.syncClient = syncClient ?? SyncClient()

        if let savedInterval = UserDefaults.standard.object(forKey: "last_synced_at") as? Double {
            let savedDate = Date(timeIntervalSince1970: savedInterval)
            self.lastSyncedAt = savedDate
            self.status = .synced(savedDate)
        }
        self.consecutiveSyncFailures = UserDefaults.standard.integer(forKey: consecutiveFailuresKey)
        if let failInterval = UserDefaults.standard.object(forKey: firstFailureAtKey) as? Double {
            self.firstFailingSyncAt = Date(timeIntervalSince1970: failInterval)
        }
    }

    private func recordSyncSuccess() {
        consecutiveSyncFailures = 0
        firstFailingSyncAt = nil
        UserDefaults.standard.removeObject(forKey: consecutiveFailuresKey)
        UserDefaults.standard.removeObject(forKey: firstFailureAtKey)
    }

    private func recordSyncFailure() {
        consecutiveSyncFailures += 1
        if firstFailingSyncAt == nil {
            let now = Date()
            firstFailingSyncAt = now
            UserDefaults.standard.set(now.timeIntervalSince1970, forKey: firstFailureAtKey)
        }
        UserDefaults.standard.set(consecutiveSyncFailures, forKey: consecutiveFailuresKey)
    }

    // MARK: - Deletion Tracking

    /// Records a deleted book ID to sync soft deletion to the server
    public func recordDeletion(bookId: UUID) {
        var list = pendingDeletedIds
        if !list.contains(bookId.uuidString) {
            list.append(bookId.uuidString)
            UserDefaults.standard.set(list, forKey: pendingDeletedKey)
        }
    }

    public var pendingDeletedIds: [String] {
        UserDefaults.standard.stringArray(forKey: pendingDeletedKey) ?? []
    }

    private func clearPendingDeletions(_ ids: [String]) {
        var current = pendingDeletedIds
        current.removeAll { ids.contains($0) }
        UserDefaults.standard.set(current, forKey: pendingDeletedKey)
    }

    // MARK: - Connectivity & Backoff Forwarders

    @discardableResult
    public func checkConnectivityAndServer(isFromPolling: Bool = false) async -> ConnectionIssue? {
        let issue = await connectivityMonitor.checkConnectivityAndServer(isFromPolling: isFromPolling)
        if issue == nil && self.status == .offline {
            self.status = .idle
        }
        return issue
    }

    public func handleSceneActive() {
        connectivityMonitor.handleSceneActive()
    }

    public func handleSceneBackground() {
        connectivityMonitor.handleSceneBackground()
    }

    @discardableResult
    public func manualRetry() async -> ConnectionIssue? {
        let issue = await connectivityMonitor.manualRetry()
        if issue == nil && self.status == .offline {
            self.status = .idle
        }
        return issue
    }

    // MARK: - Server Data Deletion (T-28 L2)

    /// Permanently removes all synced records for this device from the backend server.
    @discardableResult
    public func deleteServerData() async throws -> Int {
        let deleted = try await syncClient.deleteDeviceData(deviceId: deviceId)
        UserDefaults.standard.removeObject(forKey: "last_synced_at")
        self.lastSyncedAt = nil
        self.status = .idle
        recordSyncSuccess()
        return deleted
    }

    // MARK: - Sync Operations

    /// Convenience overload to sync directly using the current ModelContext.
    func sync(context: ModelContext) async {
        await sync(books: nil, context: context)
    }

    /// Performs sync with the backend off the main thread.
    /// Diff-building and server change reconciliation are executed on `LibraryBackgroundStore` (@ModelActor).
    func sync(books: [Book]? = nil, context: ModelContext? = nil) async {
        guard !isSyncInProgress else { return }

        guard isOnline else {
            self.status = .offline
            AppLog.sync.info("Offline. Changes preserved locally in SwiftData.")
            return
        }

        isSyncInProgress = true
        self.status = .syncing
        defer { isSyncInProgress = false }

        do {
            let container = context?.container ?? AppModelContainer.shared
            let backgroundStore = LibraryBackgroundStore(modelContainer: container)

            let tombstoneIds = pendingDeletedIds
            let changes: [UserBookSyncDto]

            if let books {
                // If caller provided books, convert them to DTOs and diff with tombstones
                let dtos = books.map { UserBookSyncDto(from: $0) }
                changes = SyncReconciler.diffForUpload(localBooks: dtos, since: lastSyncedAt, tombstoneIds: tombstoneIds)
            } else {
                // Otherwise build diff directly in background store
                changes = try await backgroundStore.buildSyncChanges(since: lastSyncedAt, tombstoneIds: tombstoneIds)
            }

            let payload = SyncRequestPayload(
                deviceId: deviceId,
                since: lastSyncedAt,
                changes: changes
            )

            let result = try await syncClient.sync(payload: payload)

            if !result.serverChanges.isEmpty {
                _ = try await backgroundStore.reconcileServerChanges(result.serverChanges)
            }

            clearPendingDeletions(tombstoneIds)
            connectivityMonitor.markServerReachable()
            recordSyncSuccess()
            self.lastSyncedAt = result.serverTime
            self.status = .synced(Date())

            AppLog.sync.info("Sync successful. Server processed \(result.processedCount, privacy: .public) books at \(result.serverTime, privacy: .public).")
        } catch {
            recordSyncFailure()
            let category = SyncErrorClassifier.classify(error)
            let userMessage = SyncErrorClassifier.userFacingErrorMessage(for: category)

            switch category {
            case .transport(let code):
                AppLog.sync.error("Sync transport failure: \(code.rawValue, privacy: .public) - \(error.localizedDescription, privacy: .public)")
                connectivityMonitor.markServerUnreachable()
                self.status = .error(userMessage)

            case .http(let statusCode, let bodySnippet):
                AppLog.sync.error("Sync HTTP failure: status \(statusCode, privacy: .public), body: \(bodySnippet, privacy: .public)")
                self.status = .error(userMessage)

            case .decoding(let details, let codingPath):
                AppLog.sync.error("Sync decoding failure at '\(codingPath, privacy: .public)': \(details, privacy: .public)")
                self.status = .error(userMessage)

            case .other(let message):
                AppLog.sync.error("Sync unexpected failure: \(message, privacy: .public)")
                self.status = .error(userMessage)
            }
        }
    }
}
