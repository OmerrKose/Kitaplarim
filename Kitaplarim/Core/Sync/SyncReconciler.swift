//
//  SyncReconciler.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation

nonisolated public struct SyncReconciler: Sendable {

    nonisolated public enum ReconcileAction: Equatable, Sendable {
        case insert(UserBookSyncDto)
        case update(UserBookSyncDto)
        case delete(id: String)
        case noOp
    }

    /// Pure reconciliation: compares incoming server changes against local book DTOs.
    /// Handles duplicate IDs in either collection safely by keeping the one with the newest `updatedAt`.
    public static func reconcile(
        serverChanges: [UserBookSyncDto],
        against localBooks: [UserBookSyncDto]
    ) -> [ReconcileAction] {
        // Safe mapping with uniquingKeysWith to avoid duplicate-key crashes
        let localMap = Dictionary(
            localBooks.map { ($0.id, $0) },
            uniquingKeysWith: { first, second in
                first.updatedAt >= second.updatedAt ? first : second
            }
        )

        // Deduplicate incoming server changes as well (keeping the latest update)
        let dedupedServerChanges = Dictionary(
            serverChanges.map { ($0.id, $0) },
            uniquingKeysWith: { first, second in
                first.updatedAt >= second.updatedAt ? first : second
            }
        ).values

        var actions: [ReconcileAction] = []
        actions.reserveCapacity(dedupedServerChanges.count)

        for change in dedupedServerChanges {
            guard UUID(uuidString: change.id) != nil else {
                actions.append(.noOp)
                continue
            }

            if let local = localMap[change.id] {
                if change.isDeleted {
                    actions.append(.delete(id: change.id))
                } else if change.updatedAt > local.updatedAt {
                    actions.append(.update(change))
                } else {
                    actions.append(.noOp)
                }
            } else {
                if !change.isDeleted {
                    actions.append(.insert(change))
                } else {
                    actions.append(.noOp)
                }
            }
        }

        return actions
    }

    /// Prepares local changes for upload to the server.
    /// Filters books modified since `since` (or all if nil), appends tombstones for deleted books,
    /// and deduplicates any conflicting IDs keeping the latest `updatedAt`.
    public static func diffForUpload(
        localBooks: [UserBookSyncDto],
        since: Date?,
        tombstoneIds: [String]
    ) -> [UserBookSyncDto] {
        let modified = localBooks.filter { book in
            guard let since else { return true }
            return book.updatedAt > since
        }

        var allChanges = modified
        for deletedId in tombstoneIds {
            if let uuid = UUID(uuidString: deletedId) {
                allChanges.append(UserBookSyncDto.tombstone(id: uuid))
            }
        }

        // Deduplicate by ID, keeping newest updatedAt
        let deduped = Dictionary(
            allChanges.map { ($0.id, $0) },
            uniquingKeysWith: { first, second in
                first.updatedAt >= second.updatedAt ? first : second
            }
        )

        return Array(deduped.values)
    }
}
