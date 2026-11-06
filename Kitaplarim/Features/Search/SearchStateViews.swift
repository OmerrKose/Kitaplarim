//
//  SearchStateViews.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

struct SearchLoadingView: View {
    let onDismissKeyboard: () -> Void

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
        .contentShape(Rectangle())
        .onTapGesture {
            onDismissKeyboard()
        }
    }
}

struct SearchErrorView: View {
    let error: AppError?
    let message: String
    var isRetrying: Bool = false
    let onRetry: () -> Void
    let onDismissKeyboard: () -> Void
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
                .foregroundStyle(isOffline ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.orange))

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
        .contentShape(Rectangle())
        .onTapGesture {
            onDismissKeyboard()
        }
    }
}

struct SearchWaitingForInputView: View {
    let onDismissKeyboard: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "text.cursor")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.tertiary)

            VStack(spacing: 6) {
                Text("Arama Yapılıyor...")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)

                Text("Aramanın başlaması için en az 3 karakter girmelisiniz.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            onDismissKeyboard()
        }
    }
}

struct SearchNoResultsView: View {
    let query: String
    let scope: SearchScope
    let onDismissKeyboard: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.tertiary)

            VStack(spacing: 6) {
                Text("Sonuç Bulunamadı")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(scope == .online
                     ? "“\(query)” için çevrimiçi sonuç bulunamadı."
                     : "“\(query)” kütüphanenizde bulunamadı.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            onDismissKeyboard()
        }
    }
}

struct SearchPromptEmptyView: View {
    let systemImage: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 64))
                .foregroundStyle(.quaternary)
                .padding(.top, 60)

            Text(title)
                .font(AppTypography.display)

            Text(subtitle)
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }
}
