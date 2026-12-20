//
//  DocumentRowView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import SwiftUI

struct DocumentRowView: View {
    let document: ReaderDocument

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            DocumentThumbnailView(document: document)

            VStack(alignment: .leading, spacing: 6) {
                Text(document.title)
                    .font(AppTypography.bookTitle)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                    .truncationMode(.middle)

                Text(DocumentFormatting.details(of: document))
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)

                DocumentProgressLine(document: document)
            }
        }
        .padding(.vertical, AppSpacing.xs)
    }
}

struct DocumentProgressLine: View {
    let document: ReaderDocument

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if document.lastOpenedAt != nil || document.isFinished {
                HStack(spacing: AppSpacing.sm) {
                    ProgressView(value: document.progress)
                        .tint(document.isFinished ? AppColors.statusRead : AppColors.primary)
                    Text(DocumentFormatting.percent(document.progress))
                        .font(AppTypography.captionBold)
                        .monospacedDigit()
                        .foregroundStyle(document.isFinished ? AppColors.statusRead : AppColors.textSecondary)
                }
            }
            Text(DocumentFormatting.status(of: document))
                .font(AppTypography.captionSmall)
                .foregroundStyle(AppColors.textTertiary)
        }
    }
}
