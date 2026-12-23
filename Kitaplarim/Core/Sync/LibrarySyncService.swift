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
                userDefaults.set(lastSyncedAt.timeIntervalSince1970, forKey: "last_synced_at")
            } else {
                userDefaults.removeObject(forKey: "last_synced_at")
            }
        }
    }

    public var deviceId: String {
        if let existing = userDefaults.string(forKey: "sync_device_id"), !existing.isEmpty {
            return existing
        }
        let newId = UUID().uuidString
        userDefaults.set(newId, forKey: "sync_device_id")
        return newId
    }

    private let connectivityMonitor: ConnectivityMonitor
    private let syncClient: SyncClient
    private let userDefaults: UserDefaults
    private var isSyncInProgress = false
    private var isDeleteInProgress = false
    private var syncFinishedWaiters: [CheckedContinuation<Void, Never>] = []
    private let pendingDeletedKey = "kitaplarim_pending_deleted_ids"
    private let pendingDeletionsKey = "kitaplarim_pending_deletions_v2"
    private let syncScopeVersionKey = "syncScopeVersion"
    private let uploadedBlobTimestampsKey = "kitaplarim_uploaded_blob_timestamps"
    private let consecutiveFailuresKey = "sync_consecutive_failures"
    private let firstFailureAtKey = "sync_first_failure_at"

    public init(
        connectivityMonitor: ConnectivityMonitor? = nil,
        syncClient: SyncClient? = nil,
        userDefaults: UserDefaults = .standard
    ) {
        self.connectivityMonitor = connectivityMonitor ?? .shared
        self.syncClient = syncClient ?? SyncClient()
        self.userDefaults = userDefaults

        if let savedInterval = userDefaults.object(forKey: "last_synced_at") as? Double {
            let savedDate = Date(timeIntervalSince1970: savedInterval)
            self.lastSyncedAt = savedDate
            self.status = .synced(savedDate)
        }
        self.consecutiveSyncFailures = userDefaults.integer(forKey: consecutiveFailuresKey)
        if let failInterval = userDefaults.object(forKey: firstFailureAtKey) as? Double {
            self.firstFailingSyncAt = Date(timeIntervalSince1970: failInterval)
        }
    }

    private func recordSyncSuccess() {
        consecutiveSyncFailures = 0
        firstFailingSyncAt = nil
        userDefaults.removeObject(forKey: consecutiveFailuresKey)
        userDefaults.removeObject(forKey: firstFailureAtKey)
    }

    private func recordSyncFailure() {
        consecutiveSyncFailures += 1
        if firstFailingSyncAt == nil {
            let now = Date()
            firstFailingSyncAt = now
            userDefaults.set(now.timeIntervalSince1970, forKey: firstFailureAtKey)
        }
        userDefaults.set(consecutiveSyncFailures, forKey: consecutiveFailuresKey)
    }

    // MARK: - Deletion Tracking

    /// Records a deleted entity (book, list, or session) to sync soft deletion to the server.
    public func recordDeletion(kind: PendingDeletion.Kind, id: UUID) {
        var list = pendingDeletions
        let idStr = id.uuidString
        if !list.contains(where: { $0.kind == kind && $0.id == idStr }) {
            list.append(PendingDeletion(kind: kind, id: idStr))
            savePendingDeletions(list)
        }
    }

    /// Records a deleted book ID to sync soft deletion to the server.
    public func recordDeletion(bookId: UUID) {
        recordDeletion(kind: .book, id: bookId)
    }

    public var pendingDeletions: [PendingDeletion] {
        var result: [PendingDeletion] = []
        if let data = userDefaults.data(forKey: pendingDeletionsKey),
           let decoded = try? JSONDecoder().decode([PendingDeletion].self, from: data) {
            result = decoded
        }
        // Seamlessly migrate any legacy book-only pending deletion IDs
        if let legacy = userDefaults.stringArray(forKey: pendingDeletedKey), !legacy.isEmpty {
            for id in legacy where !result.contains(where: { $0.kind == .book && $0.id == id }) {
                result.append(PendingDeletion(kind: .book, id: id))
            }
            savePendingDeletions(result)
            userDefaults.removeObject(forKey: pendingDeletedKey)
        }
        return result
    }

    public var pendingDeletedIds: [String] {
        pendingDeletions.filter { $0.kind == .book }.map(\.id)
    }

    private func savePendingDeletions(_ list: [PendingDeletion]) {
        if let data = try? JSONEncoder().encode(list) {
            userDefaults.set(data, forKey: pendingDeletionsKey)
        }
    }

    private func clearPendingDeletions(_ cleared: [PendingDeletion]) {
        let clearedSet = Set(cleared.map { "\($0.kind.rawValue)|\($0.id)" })
        var current = pendingDeletions
        current.removeAll { clearedSet.contains("\($0.kind.rawValue)|\($0.id)") }
        savePendingDeletions(current)
    }

    private func clearAllPendingDeletions() {
        userDefaults.removeObject(forKey: pendingDeletedKey)
        userDefaults.removeObject(forKey: pendingDeletionsKey)
    }

    private func loadUploadedBlobTimestamps() -> [String: Double] {
        guard let data = userDefaults.data(forKey: uploadedBlobTimestampsKey),
              let map = try? JSONDecoder().decode([String: Double].self, from: data) else {
            return [:]
        }
        return map
    }

    private func saveUploadedBlobTimestamps(_ map: [String: Double]) {
        if let data = try? JSONEncoder().encode(map) {
            userDefaults.set(data, forKey: uploadedBlobTimestampsKey)
        }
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

    // MARK: - Unified Data Deletion

    public enum DeleteAllDataError: Error, Sendable {
        case serverFailed(any Error)
        case localPurgeFailed(any Error)
    }

    /// Atomically deletes all synced server records first, then purges local library data
    /// (Book, LibraryList, ReadingSession, DailyReadingLog) while preserving ReaderDocuments and backups.
    /// Waits for any in-flight sync and prevents concurrent syncs until complete.
    @discardableResult
    public func deleteAllData(context: ModelContext) async throws -> Int {
        try await deleteAllData(context: context, beforeLocalSave: nil)
    }

    @discardableResult
    internal func deleteAllData(
        context: ModelContext,
        beforeLocalSave: (() throws -> Void)?
    ) async throws -> Int {
        guard !isDeleteInProgress else { return 0 }
        isDeleteInProgress = true
        defer { isDeleteInProgress = false }

        if isSyncInProgress {
            await withCheckedContinuation { continuation in
                syncFinishedWaiters.append(continuation)
            }
        }

        // 1. Delete on server first. If this throws, nothing local is touched.
        let response: SyncClient.DeleteDeviceDataResponse
        do {
            response = try await syncClient.deleteDeviceData(deviceId: deviceId)
        } catch {
            throw DeleteAllDataError.serverFailed(error)
        }

        // 2. Server is already wiped — immediately persist cursor & clear tombstones so a retry or
        //    next sync can never re-upload old books even if the local SwiftData purge fails below.
        clearAllPendingDeletions()
        userDefaults.removeObject(forKey: uploadedBlobTimestampsKey)
        SyncedSettings.clearTimestamps(userDefaults: userDefaults)
        self.lastSyncedAt = response.serverTime
        self.status = .synced(response.serverTime)
        recordSyncSuccess()

        // 3. Purge local SwiftData library models (ReaderDocument & backups preserved).
        do {
            for book in try context.fetch(FetchDescriptor<Book>()) {
                context.delete(book)
            }
            for list in try context.fetch(FetchDescriptor<LibraryList>()) {
                context.delete(list)
            }
            for session in try context.fetch(FetchDescriptor<ReadingSession>()) {
                context.delete(session)
            }
            for log in try context.fetch(FetchDescriptor<DailyReadingLog>()) {
                context.delete(log)
            }
            for unlock in try context.fetch(FetchDescriptor<BadgeUnlock>()) {
                context.delete(unlock)
            }
            try beforeLocalSave?()
            try context.save()
        } catch {
            throw DeleteAllDataError.localPurgeFailed(error)
        }

        // 4. Refresh widgets, end Live Activity, clear cover cache.
        WidgetDataSyncService.shared.syncImmediately(books: [])
        ReadingLiveActivityService.shared.endActivity()
        await ImageCache.shared.clearCache()

        return response.deletedCount
    }

    // MARK: - Sync Operations

    /// Convenience overload to sync directly using the current ModelContext.
    func sync(context: ModelContext) async {
        await sync(books: nil, context: context)
    }

    /// Performs sync with the backend off the main thread.
    /// Diff-building and server change reconciliation are executed on `LibraryBackgroundStore` (@ModelActor).
    func sync(books: [Book]? = nil, context: ModelContext? = nil) async {
        guard !isSyncInProgress && !isDeleteInProgress else { return }

        guard isOnline else {
            self.status = .offline
            AppLog.sync.info("Offline. Changes preserved locally in SwiftData.")
            return
        }

        isSyncInProgress = true
        self.status = .syncing
        defer {
            isSyncInProgress = false
            let waiters = syncFinishedWaiters
            syncFinishedWaiters.removeAll()
            for waiter in waiters {
                waiter.resume()
            }
        }

        do {
            let container = context?.container ?? AppModelContainer.shared
            let backgroundStore = LibraryBackgroundStore(modelContainer: container)

            let currentScopeVersion = userDefaults.integer(forKey: syncScopeVersionKey)
            let isFirstExpandedUpload = currentScopeVersion < 2
            let uploadSince: Date? = isFirstExpandedUpload ? nil : lastSyncedAt
            let currentDeletions = pendingDeletions
            var blobTimestamps = loadUploadedBlobTimestamps()

            let batch = try await backgroundStore.buildFullSyncBatch(
                deviceId: deviceId,
                since: uploadSince,
                pendingDeletions: currentDeletions,
                uploadedBlobTimestamps: blobTimestamps
            )
            let localProfilePhotoAtBefore = userDefaults.double(forKey: "profilePhotoUpdatedAt")
            let localAvatarBase64Before = userDefaults.string(forKey: "profileAvatarBase64") ?? ""
            if !localAvatarBase64Before.isEmpty && localProfilePhotoAtBefore == 0 {
                userDefaults.set(Date().timeIntervalSince1970, forKey: "profilePhotoUpdatedAt")
            }

            let settingDtos = SyncedSettings.buildDtos(since: uploadSince, userDefaults: userDefaults)

            let payload = SyncRequestPayload(
                deviceId: deviceId,
                since: lastSyncedAt,
                changes: batch.books,
                lists: batch.lists,
                sessions: batch.sessions,
                dailyLogs: batch.dailyLogs,
                badgeUnlocks: batch.badgeUnlocks,
                settings: settingDtos
            )

            let result = try await syncClient.sync(payload: payload)

            let blobDownloads = try await backgroundStore.reconcileFullSyncResponse(result)
            _ = SyncedSettings.applyServerSettings(result.serverSettings, userDefaults: userDefaults)

            clearPendingDeletions(currentDeletions)
            if isFirstExpandedUpload {
                userDefaults.set(2, forKey: syncScopeVersionKey)
            }
            connectivityMonitor.markServerReachable()
            recordSyncSuccess()
            self.lastSyncedAt = result.serverTime
            self.status = .synced(Date())

            // Sync cover blobs & profile photo with max 2 concurrent requests
            let uploadedKeys = await syncBlobs(
                uploads: batch.blobUploads,
                downloads: blobDownloads,
                deletions: currentDeletions,
                backgroundStore: backgroundStore
            )
            if !uploadedKeys.isEmpty {
                for (key, ts) in uploadedKeys {
                    blobTimestamps[key] = ts
                }
            }
            await syncProfilePhotoBlob(
                localPhotoAtBefore: localProfilePhotoAtBefore,
                serverSettings: result.serverSettings,
                blobTimestamps: &blobTimestamps
            )
            saveUploadedBlobTimestamps(blobTimestamps)

            AppLog.sync.info("Sync successful. Server processed \(result.processedCount, privacy: .public) records at \(result.serverTime, privacy: .public).")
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

    // MARK: - Blob Sync (max 2 concurrent)

    private func syncBlobs(
        uploads: [SyncBlobUploadItem],
        downloads: [SyncBlobDownloadItem],
        deletions: [PendingDeletion],
        backgroundStore: LibraryBackgroundStore
    ) async -> [String: Double] {
        let client = syncClient
        let currentDeviceId = deviceId
        var completedUploads: [String: Double] = [:]

        // Upload covers in batches of 2
        var index = 0
        while index < uploads.count {
            let end = min(index + 2, uploads.count)
            let slice = Array(uploads[index..<end])
            await withTaskGroup(of: (String, Double)?.self) { group in
                for item in slice {
                    group.addTask {
                        guard let jpeg = SyncBlobHelper.prepareJpeg(item.imageData) else { return nil }
                        do {
                            try await client.uploadBlob(kind: item.kind, id: item.id, deviceId: currentDeviceId, jpegData: jpeg)
                            return ("\(item.kind):\(item.id)", item.coverUpdatedAt.timeIntervalSince1970)
                        } catch {
                            return nil
                        }
                    }
                }
                for await pair in group {
                    if let (key, ts) = pair {
                        completedUploads[key] = ts
                    }
                }
            }
            index = end
        }

        // Download newer server covers in batches of 2
        index = 0
        while index < downloads.count {
            let end = min(index + 2, downloads.count)
            let slice = Array(downloads[index..<end])
            await withTaskGroup(of: Void.self) { group in
                for item in slice {
                    group.addTask {
                        do {
                            if let data = try await client.downloadBlob(kind: item.kind, id: item.id, deviceId: currentDeviceId) {
                                try await backgroundStore.applyDownloadedBlob(
                                    kind: item.kind,
                                    id: item.id,
                                    data: data,
                                    coverUpdatedAt: item.coverUpdatedAt
                                )
                            }
                        } catch {
                            // Blob failures do not fail JSON sync; retried on next cycle
                        }
                    }
                }
            }
            index = end
        }

        // Delete blobs for deleted books/lists (best-effort)
        for del in deletions where del.kind == .book || del.kind == .list {
            let kind = del.kind == .book ? "book-cover" : "list-cover"
            try? await client.deleteBlob(kind: kind, id: del.id, deviceId: currentDeviceId)
        }

        return completedUploads
    }

    /// Uploads, downloads, or deletes the profile photo blob based on `profilePhotoUpdatedAt`.
    private func syncProfilePhotoBlob(
        localPhotoAtBefore: Double,
        serverSettings: [SettingSyncDto],
        blobTimestamps: inout [String: Double]
    ) async {
        let blobKey = "profile-photo:avatar"
        let currentDeviceId = deviceId
        let currentAvatar = userDefaults.string(forKey: "profileAvatarBase64") ?? ""
        let currentPhotoAt = userDefaults.double(forKey: "profilePhotoUpdatedAt")

        // Check if server delivered a newer profilePhotoUpdatedAt
        if let serverSetting = serverSettings.first(where: { $0.key == "profilePhotoUpdatedAt" }) {
            let serverTs: Double
            switch serverSetting.value {
            case .double(let d): serverTs = d
            case .int(let i):    serverTs = Double(i)
            default:             serverTs = 0
            }

            if serverTs == 0 {
                if !currentAvatar.isEmpty {
                    userDefaults.set("", forKey: "profileAvatarBase64")
                }
                blobTimestamps.removeValue(forKey: blobKey)
                return
            }

            if serverTs > localPhotoAtBefore + 0.5 || currentAvatar.isEmpty {
                if let data = try? await syncClient.downloadBlob(kind: "profile-photo", id: "avatar", deviceId: currentDeviceId),
                   let encoded = await ProfileAvatar.encode(data) {
                    userDefaults.set(encoded, forKey: "profileAvatarBase64")
                    blobTimestamps[blobKey] = serverTs
                }
                return
            }
        }

        // Local photo removed -> delete server blob if previously uploaded
        if currentAvatar.isEmpty {
            if blobTimestamps[blobKey] != nil {
                try? await syncClient.deleteBlob(kind: "profile-photo", id: "avatar", deviceId: currentDeviceId)
                blobTimestamps.removeValue(forKey: blobKey)
            }
            return
        }

        // Local photo newer than last uploaded timestamp -> upload JPEG blob
        let lastUploaded = blobTimestamps[blobKey] ?? 0
        if currentPhotoAt > lastUploaded + 0.5,
           let rawData = Data(base64Encoded: currentAvatar),
           let jpeg = SyncBlobHelper.prepareJpeg(rawData) {
            do {
                try await syncClient.uploadBlob(kind: "profile-photo", id: "avatar", deviceId: currentDeviceId, jpegData: jpeg)
                blobTimestamps[blobKey] = currentPhotoAt
            } catch {
                // Retried on next sync cycle
            }
        }
    }
}
