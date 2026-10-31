//
//  ConnectionStatusBanner.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 23.10.2026.
//

import SwiftUI

struct ConnectionStatusBanner: View {
    let issue: LibrarySyncService.ConnectionIssue
    var onRetry: (() async -> Void)? = nil

    @State private var syncService = LibrarySyncService.shared
    @ScaledMetric(relativeTo: .title3) private var iconSize: CGFloat = 20
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: issue == .wifiOff ? "wifi.slash" : "exclamationmark.icloud.fill")
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(issue == .wifiOff ? .red : .orange)
                .frame(width: 36, height: 36)
                .background((issue == .wifiOff ? Color.red : Color.orange).opacity(0.14))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(issue.title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(AppColors.textPrimary)
                Text(issue == .wifiOff ? "Wi-Fi'ı Denetim Merkezi veya Ayarlar > Wi-Fi üzerinden açabilirsiniz." : "Katalog sunucusu yanıt vermiyor")
                    .font(AppTypography.captionSmall)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(3)
            }

            Spacer(minLength: 4)

            if syncService.isCheckingConnection {
                ProgressView()
                    .controlSize(.small)
            } else {
                Button {
                    if issue == .wifiOff, let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    } else {
                        Task {
                            if let onRetry {
                                await onRetry()
                            } else {
                                _ = await syncService.manualRetry()
                            }
                        }
                    }
                } label: {
                    Text(issue == .wifiOff ? "Uygulama Ayarları" : "Yeniden Dene")
                        .font(AppTypography.captionBold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppColors.secondarySurface)
                        .foregroundStyle(AppColors.primary)
                        .clipShape(Capsule())
                        .appCapsuleBorder()
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous)
                .stroke((issue == .wifiOff ? Color.red : Color.orange).opacity(0.45), lineWidth: 1)
        )
        .padding(.horizontal, AppSpacing.md)
    }
}
