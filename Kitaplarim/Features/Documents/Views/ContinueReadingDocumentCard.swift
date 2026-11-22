//
//  ContinueReadingDocumentCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import SwiftUI

struct ContinueReadingDocumentCard: View {
    let document: ReaderDocument
    var onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("KALDIĞIN YERDEN DEVAM ET")
                .font(AppTypography.smallCaps)
                .tracking(AppTypography.smallCapsTracking)
                .foregroundStyle(AppColors.textSecondary)

            HStack(alignment: .top, spacing: AppSpacing.md) {
                DocumentThumbnailView(document: document, size: CGSize(width: 64, height: 86))

                VStack(alignment: .leading, spacing: 6) {
                    Text(document.title)
                        .font(AppTypography.cardTitle)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(2)

                    Text(progressSummary)
                        .font(AppTypography.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(AppColors.textSecondary)

                    ProgressView(value: document.progress)
                        .tint(AppColors.primary)
                }
            }

            Button(action: onContinue) {
                Label("Devam Et", systemImage: "book")
                    .font(AppTypography.bodyMedium)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppColors.primaryFill)
                    .foregroundStyle(AppColors.onPrimaryFill)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, AppSpacing.sm)
        .listCardRowStyle()
    }

    /// Percentage, plus the page position for PDFs.
    private var progressSummary: String {
        let percent = DocumentFormatting.percent(document.progress)
        guard let position = DocumentFormatting.position(of: document) else { return percent }
        return "\(percent) · \(position)"
    }
}
