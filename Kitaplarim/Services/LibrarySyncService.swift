//
//  LibrarySyncService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.09.2026.
//

import Foundation
import Network
import Observation

@Observable
@MainActor
public final class LibrarySyncService {
    public static let shared = LibrarySyncService()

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

    public var status: SyncStatus = .idle
    public var isOnline: Bool = true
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

    public var deviceId: String {
        if let existing = UserDefaults.standard.string(forKey: "sync_device_id"), !existing.isEmpty {
            return existing
        }
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: "sync_device_id")
        return newId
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
                let becameOnline = !self.isOnline && reachable
                self.isOnline = reachable

                if reachable {
                    if becameOnline && self.status == .offline {
                        #if DEBUG
                        print("🌐 [LibrarySyncService] Network restored. Ready for sync.")
                        #endif
                    }
                } else {
                    self.status = .offline
                }
            }
        }
        monitor.start(queue: monitorQueue)
    }

    /// Performs sync with the backend. Safe to call anytime; if offline, marks as pending.
    public func sync(books: [Book]) async {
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

            let changes = books.map { UserBookSyncDto(from: $0) }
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

            self.lastSyncedAt = result.serverTime
            self.status = .synced(Date())

            #if DEBUG
            print("✅ [LibrarySyncService] Sync successful. Server processed \(result.processedCount) books at \(result.serverTime).")
            #endif
        } catch {
            #if DEBUG
            print("⚠️ [LibrarySyncService] Sync failed: \(error.localizedDescription)")
            #endif
            self.status = .error(error.localizedDescription)
        }

        isSyncInProgress = false
    }
}
