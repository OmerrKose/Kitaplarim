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

    private var tint: Color { issue == .wifiOff ? .red : .orange }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: issue == .wifiOff ? "wifi.slash" : "exclamationmark.triangle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.14))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(issue == .wifiOff ? "İnternet bağlantısı yok" : "Sunucuya bağlanılamadı")
                    .font(AppTypography.subheadlineBold)
                    .foregroundStyle(AppColors.textPrimary)

                Text(subtitle)
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textSecondary)
            }
            .lineLimit(2)

            Spacer(minLength: 4)

            if syncService.isCheckingConnection {
                ProgressView()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                .stroke(tint.opacity(0.35), lineWidth: 1)
        )
        .appShadow(AppShadow.subtle)
        .padding(.horizontal, AppSpacing.md)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        if syncService.isCheckingConnection {
            return "Kontrol ediliyor…"
        }
        return issue == .wifiOff
            ? "Bağlantı gelince otomatik eşitlenecek"
            : "Otomatik olarak yeniden deneniyor"
    }
}
