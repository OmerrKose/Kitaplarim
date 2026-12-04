//
//  SearchStateViews.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

struct SearchLoadingView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
                .scaleEffect(1.4)
                .tint(AppColors.primary)

            Text("Kitaplar Aranıyor...")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct SearchErrorView: View {
    let error: AppError?
    let message: String
    var isRetrying: Bool = false
    let onRetry: () -> Void

    private var isOffline: Bool {
        if case .networkUnavailable = error {
            return true
        }
        return false
    }

    var body: some View {
        let title = isOffline ? "İnternet Bağlantısı Yok" : "Sunucuya Bağlanılamıyor"
        let iconName = isOffline ? "wifi.slash" : "exclamationmark.triangle.fill"

        VStack(spacing: 16) {
            Image(systemName: iconName)
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(isOffline ? AnyShapeStyle(AppColors.textSecondary) : AnyShapeStyle(AppColors.warning))

            VStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
            }

            if isRetrying {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Kontrol ediliyor…")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .padding(.top, 4)
            } else {
                Button {
                    onRetry()
                } label: {
                    Label("Tekrar Dene", systemImage: "arrow.clockwise")
                        .font(.system(size: 15, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.primaryFill)
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct SearchWaitingForInputView: View {
    var body: some View {
        KitaplarimEmptyStateView(
            title: "Arama Yapılıyor...",
            systemImage: "text.cursor",
            description: "Aramanın başlaması için en az 3 karakter girmelisiniz."
        )
    }
}

struct SearchNoResultsView: View {
    let query: String
    let scope: SearchScope

    // LocalizedStringKey interpolation passes the query as an argument, so it is never parsed as markdown.
    private var message: LocalizedStringKey {
        scope == .online
            ? "“\(query)” için çevrimiçi sonuç bulunamadı."
            : "“\(query)” kütüphanenizde bulunamadı."
    }

    var body: some View {
        KitaplarimEmptyStateView(
            title: "Sonuç Bulunamadı",
            systemImage: "magnifyingglass",
            description: message
        )
    }
}

struct SearchPromptEmptyView: View {
    let systemImage: String
    let title: String
    let subtitle: String

    var body: some View {
        KitaplarimEmptyStateView(
            title: title,
            systemImage: systemImage,
            description: subtitle
        )
        .padding(.top, 40)
    }
}
