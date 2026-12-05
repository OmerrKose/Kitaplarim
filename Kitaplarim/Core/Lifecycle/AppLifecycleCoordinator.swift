//
//  AppLifecycleCoordinator.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import SwiftData

@MainActor
final class AppLifecycleCoordinator {
    static let shared = AppLifecycleCoordinator()

    private struct DarwinRegistration {
        nonisolated(unsafe) static var isRegistered = false
    }

    private var lastForegroundHealthCheckAt: Date?

    private init() {}

    /// Registers the Darwin notify observer once so widget background page updates bridge into NotificationCenter.
    func registerDarwinWidgetObserver() {
        guard !DarwinRegistration.isRegistered else { return }
        DarwinRegistration.isRegistered = true

        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let callback: CFNotificationCallback = { _, _, _, _, _ in
            Task { @MainActor in
                NotificationCenter.default.post(name: WidgetDataSyncService.localNotificationName, object: nil)
            }
        }
        CFNotificationCenterAddObserver(
            center,
            nil,
            callback,
            WidgetDataSyncService.darwinNotificationName as CFString,
            nil,
            .deliverImmediately
        )
    }

    /// Handles app launch / initial ContentView appearance.
    func handleAppAppear(books: [Book], context: ModelContext) {
        registerDarwinWidgetObserver()
        WidgetDataSyncService.shared.reconcileFromWidget(books: books, context: context)
        WidgetDataSyncService.shared.sync(books: books)
        BookGenreMigrationService.shared.migrateIfNeeded(books: books, context: context)
        BookTitleRefreshService.shared.refreshIfNeeded(books: books, context: context)

        lastForegroundHealthCheckAt = Date()
        Task {
            let issue = await LibrarySyncService.shared.checkConnectivityAndServer()
            if issue == nil {
                await LibrarySyncService.shared.sync(books: books, context: context)
            }
        }
        Task { await CloudBackupService.shared.performAutoBackupIfNeeded() }
        NotificationScheduler.shared.configureDelegate()
    }

    /// Handles scene phase transitions (e.g. active, background).
    func handleScenePhaseChange(to newPhase: ScenePhase, books: [Book], context: ModelContext) {
        switch newPhase {
        case .active:
            LibrarySyncService.shared.handleSceneActive()
            WidgetDataSyncService.shared.reconcileFromWidget(books: books, context: context)
            WidgetDataSyncService.shared.sync(books: books)
            let recentlyChecked = lastForegroundHealthCheckAt.map { Date().timeIntervalSince($0) < 2.0 } ?? false
            if !recentlyChecked {
                lastForegroundHealthCheckAt = Date()
                Task {
                    let issue = await LibrarySyncService.shared.checkConnectivityAndServer()
                    if issue == nil {
                        await LibrarySyncService.shared.sync(books: books, context: context)
                    }
                }
            }
            Task {
                await NotificationScheduler.shared.refreshDailyReminderScheduleIfNeeded()
            }

        case .background:
            LibrarySyncService.shared.handleSceneBackground()
            WidgetDataSyncService.shared.reconcileFromWidget(books: books, context: context)
            WidgetDataSyncService.shared.syncImmediately(books: books)

        default:
            break
        }
    }

    /// Handles book changes (widget fingerprint updates) by resyncing widgets and the server.
    func handleBooksChanged(books: [Book], context: ModelContext) {
        WidgetDataSyncService.shared.sync(books: books)
        Task {
            await LibrarySyncService.shared.sync(books: books, context: context)
        }
    }

    /// Reconciles local data when a widget Darwin notification arrives.
    func handleWidgetNotification(books: [Book], context: ModelContext) {
        WidgetDataSyncService.shared.reconcileFromWidget(books: books, context: context)
    }

    /// Syncs library with server when connectivity is restored.
    func handleConnectivityRestored(books: [Book], context: ModelContext) {
        Task {
            await LibrarySyncService.shared.sync(books: books, context: context)
        }
    }
}
