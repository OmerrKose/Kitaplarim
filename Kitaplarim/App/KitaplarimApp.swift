//
//  KitaplarimApp.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

@main
struct KitaplarimApp: App {


    init() {
        ThemeManager.configureNavigationBarAppearance()
        ReadingGoalStore.migrateLegacyKeys()
        DiagnosticsService.shared.start()
        NotificationScheduler.shared.configureDelegate()
        #if DEBUG
        DemoDataSeeder.seedIfRequested(into: AppModelContainer.shared)
        #endif
    }
    var sharedModelContainer: ModelContainer = AppModelContainer.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .appColorScheme()
        }
        .modelContainer(sharedModelContainer)
    }
}
