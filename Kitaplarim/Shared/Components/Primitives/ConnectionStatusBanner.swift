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
    @State private var isCollapsed = false
    @State private var isRetrying = false
    var body: some View {
        Group {
            if isCollapsed {
                collapsedPill
            } else {
                compactStrip
            }
        }
        .task(id: issue) {
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled {
                withAnimation(AppAnimation.spring) {
                    isCollapsed = true
                }
            }
        }
    }

    // MARK: - Compact Single-Line Strip (~40-44pt)
    private var compactStrip: some View {
        HStack(spacing: 8) {
            Image(systemName: issue == .wifiOff ? "wifi.slash" : "exclamationmark.triangle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(issue == .wifiOff ? .red : .orange)
                .frame(width: 24, height: 24)
                .background((issue == .wifiOff ? Color.red : Color.orange).opacity(0.14))
                .clipShape(Circle())

            Text(issue == .wifiOff ? "İnternet bağlantısı yok" : "Sunucu yanıt vermiyor")
                .font(AppTypography.captionBold)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1)

            Spacer(minLength: 4)

            if syncService.isCheckingConnection || isRetrying {
                HStack(spacing: 6) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Kontrol ediliyor…")
                        .font(AppTypography.captionSmall)
                        .foregroundStyle(AppColors.textSecondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            } else {
                Button {
                    triggerRetry()
                } label: {
                    Text(issue == .wifiOff ? "Ayarlar" : "Tekrar Dene")
                        .font(AppTypography.captionSmall)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppColors.secondarySurface)
                        .foregroundStyle(AppColors.primary)
                        .clipShape(Capsule())
                        .appCapsuleBorder()
                }
                .buttonStyle(.plain)
            }

            Button {
                withAnimation(AppAnimation.spring) {
                    isCollapsed = true
                }
            } label: {
                Image(systemName: "chevron.up")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppColors.textTertiary)
                    .frame(width: 20, height: 20)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Daralt")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(minHeight: 40)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                .stroke((issue == .wifiOff ? Color.red : Color.orange).opacity(0.35), lineWidth: 1)
        )
        .appShadow(AppShadow.subtle)
        .padding(.horizontal, AppSpacing.md)
    }

    // MARK: - Collapsed Pill (~28pt)
    private var collapsedPill: some View {
        HStack(spacing: 6) {
            if syncService.isCheckingConnection || isRetrying {
                ProgressView()
                    .controlSize(.small)
                Text("Kontrol ediliyor…")
                    .font(AppTypography.captionSmall)
                    .foregroundStyle(AppColors.textSecondary)
            } else {
                Image(systemName: issue == .wifiOff ? "wifi.slash" : "exclamationmark.triangle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(issue == .wifiOff ? .red : .orange)

                Text(issue == .wifiOff ? "Çevrimdışı" : "Bağlantı Hatası")
                    .font(AppTypography.captionSmall)
                    .foregroundStyle(AppColors.textSecondary)

                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(AppColors.card)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke((issue == .wifiOff ? Color.red : Color.orange).opacity(0.35), lineWidth: 1)
        )
        .appShadow(AppShadow.subtle)
        .contentShape(Capsule())
        .onTapGesture {
            withAnimation(AppAnimation.spring) {
                isCollapsed = false
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(issue == .wifiOff ? "Çevrimdışı mod, genişletmek için dokunun" : "Bağlantı hatası, genişletmek için dokunun")
    }

    private func triggerRetry() {
        if issue == .wifiOff, let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        } else {
            Task {
                isRetrying = true
                defer { isRetrying = false }
                if let onRetry {
                    await onRetry()
                } else {
                    _ = await syncService.manualRetry()
                }
            }
        }
    }
}
