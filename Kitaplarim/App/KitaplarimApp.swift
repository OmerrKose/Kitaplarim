//
//  KitaplarimApp.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import UIKit

@main
struct KitaplarimApp: App {
    private let containerResult: Result<ModelContainer, Error>

    init() {
        ThemeManager.configureNavigationBarAppearance()
        ReadingGoalStore.migrateLegacyKeys()
        DiagnosticsService.shared.start()
        NotificationScheduler.shared.configureDelegate()
        let result = AppModelContainer.loadResult
        self.containerResult = result
        #if DEBUG
        if case .success(let container) = result {
            DemoDataSeeder.seedIfRequested(into: container)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            switch containerResult {
            case .success(let container):
                ContentView()
                    .appColorScheme()
                    .modelContainer(container)
            case .failure(let error):
                PersistenceRecoveryView(errorDescription: error.localizedDescription)
                    .appColorScheme()
            }
        }
    }
}

/// Displayed when the persistent SwiftData store cannot be opened (e.g. migration failure),
/// preventing silent fallback to an ephemeral in-memory store.
private struct PersistenceRecoveryView: View {
    let errorDescription: String
    @State private var copied = false

    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            Spacer()

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(AppColors.warning)

            VStack(spacing: 8) {
                Text("Verilerin açılamadı")
                    .font(AppTypography.display)
                    .foregroundStyle(AppColors.textPrimary)

                Text("Kitaplık veritabanı şu anda açılamıyor. Verilerin silinmedi; uygulamayı kapatıp yeniden açmayı deneyebilir veya destek için hata detayını kopyalayabilirsin.")
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, AppSpacing.md)

            Text("Yerel yedek dosyaların Dosyalar uygulamasındaki Kitaplarım klasöründe güvende tutulur.")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, AppSpacing.lg)

            Button {
                UIPasteboard.general.string = errorDescription
                copied = true
            } label: {
                Label(copied ? "Hata Detayı Kopyalandı" : "Hata Detayını Kopyala", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(ActionButtonStyle())
            .padding(.horizontal, AppSpacing.xl)

            Spacer()
        }
        .padding(AppSpacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .paperBackground()
    }
}
