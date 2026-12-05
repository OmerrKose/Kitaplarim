//
//  ConnectionStatusBanner.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 23.10.2026.
//

import SwiftUI

/// Passive status strip: no buttons, no collapse. `ConnectivityMonitor` polls the
/// server on a fixed interval and the strip disappears once the connection is back.
struct ConnectionStatusBanner: View {
    let issue: LibrarySyncService.ConnectionIssue

    @State private var syncService = LibrarySyncService.shared

    private var iconColor: Color { issue == .wifiOff ? AppColors.destructive : AppColors.warning }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: issue == .wifiOff ? "wifi.slash" : "icloud.slash")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(iconColor)

            Text(message)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
                .lineLimit(1)

            Spacer(minLength: 4)

            if syncService.isCheckingConnection {
                ProgressView()
                    .controlSize(.mini)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
        .background(AppColors.secondarySurface)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
        .padding(.horizontal, AppSpacing.md)
        .accessibilityElement(children: .combine)
    }

    private var message: String {
        if syncService.isCheckingConnection {
            return "Bağlantı kontrol ediliyor…"
        }
        return issue == .wifiOff
            ? "İnternet yok · Çevrimdışı mod"
            : "Sunucuya bağlanılamadı · Yeniden deneniyor"
    }
}

/// Calm single-line strip surfaced on the home screen when sync fails persistently
/// (3+ consecutive attempts or >24h) even while the server is reachable.
struct SyncFailureStatusBanner: View {
    let onTapDetails: () -> Void

    var body: some View {
        Button(action: onTapDetails) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.icloud")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.warning)

                Text("Senkronizasyon başarısız")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Text("Ayrıntı")
                    .font(AppTypography.captionBold)
                    .foregroundStyle(AppColors.primary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
            .background(AppColors.secondarySurface)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, AppSpacing.md)
        .accessibilityLabel("Senkronizasyon başarısız, ayrıntılar için dokunun")
    }
}
