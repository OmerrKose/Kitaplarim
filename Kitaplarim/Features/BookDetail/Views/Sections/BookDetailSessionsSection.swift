//
//  BookDetailSessionsSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailSessionsSection: View {
    let book: Book

    private var recentSessions: [ReadingSession] {
        Array(book.safeSessions.sorted(by: { $0.date > $1.date }).prefix(5))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Label("Okuma Seansları (\(book.safeSessions.count))", systemImage: "clock.arrow.circlepath")
                    .font(.system(.headline, design: .serif).weight(.bold))
                    .foregroundStyle(AppColors.primaryText)

                Spacer()

                if let pace = book.averageMinutesPerPage {
                    Text("Ort. \(String(format: "%.1f", pace)) dk/sf")
                        .font(AppTypography.captionSmall)
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(AppColors.secondarySurface)
                        .clipShape(Capsule())
                }
            }

            VStack(spacing: 0) {
                ForEach(recentSessions) { session in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(session.pagesRead) sayfa okundu (s. \(session.startPage) - \(session.endPage))")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppColors.textPrimary)

                            Text(session.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2)
                                .foregroundStyle(AppColors.secondaryText)
                        }

                        Spacer()

                        Text(session.formattedDuration)
                            .font(AppTypography.captionBold)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, AppSpacing.cardPadding)

                    if session.id != recentSessions.last?.id {
                        Divider()
                            .padding(.leading, AppSpacing.cardPadding)
                    }
                }
            }
            .background(AppColors.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
            .appSubtleBorder(radius: AppRadius.card)
        }
    }
}
