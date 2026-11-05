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
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Çevrimiçi Sonuçlar", count: results.count, countUnit: "SONUÇ")
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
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
                            .tint(AppColors.primary)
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
                            .foregroundStyle(AppColors.primary)
                        Spacer()
                    }
                    .padding(.vertical, 12)
                }
            }
            .background(AppColors.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
            .appSubtleBorder(radius: AppRadius.card)
            .padding(.horizontal, 16)
            .animation(AppAnimation.spring, value: results.count)
        }
    }
}
