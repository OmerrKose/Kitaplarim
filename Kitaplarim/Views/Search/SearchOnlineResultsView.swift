//
//  SearchOnlineResultsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

struct SearchOnlineResultsView: View {
    let results: [BookItem]
    let existingBookProvider: (BookItem) -> Book?
    let onAdd: (BookItem, ReadingStatus) -> Void
    let onChangeStatus: (Book, ReadingStatus) -> Void
    let onLoadNextPage: () -> Void
    let onRetryNextPage: () -> Void
    let isLoadingNextPage: Bool
    let nextPageErrorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("\(results.count) Çevrimiçi Sonuç")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            VStack(spacing: 0) {
                ForEach(Array(results.enumerated()), id: \.element.id) { index, item in
                    let matched = existingBookProvider(item)
                    NavigationLink(destination: BookPreviewDetail(item: item, onAdd: { status in
                        onAdd(item, status)
                    })) {
                        BookSearchRow(
                            item: item,
                            existingBook: matched,
                            onAdd: { status in onAdd(item, status) },
                            onChangeStatus: onChangeStatus
                        )
                    }
                    .buttonStyle(.plain)
                    .animation(.spring(response: 0.3), value: matched?.status)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onAppear {
                        if index >= results.count - 3 {
                            onLoadNextPage()
                        }
                    }

                    if index < results.count - 1 {
                        Divider()
                            .padding(.leading, 82)
                    }
                }

                if isLoadingNextPage {
                    HStack {
                        Spacer()
                        ProgressView()
                            .controlSize(.regular)
                            .tint(AppColors.accent)
                            .padding(.vertical, 14)
                        Spacer()
                    }
                }

                if let nextPageErrorMessage {
                    HStack(spacing: 8) {
                        Spacer()
                        Text(nextPageErrorMessage)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                        Button("Tekrar Dene", action: onRetryNextPage)
                            .font(AppTypography.captionBold)
                            .foregroundStyle(AppColors.accent)
                        Spacer()
                    }
                    .padding(.vertical, 12)
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
            )
            .padding(.horizontal, 16)
            .animation(AppAnimation.spring, value: results.count)
        }
    }
}
