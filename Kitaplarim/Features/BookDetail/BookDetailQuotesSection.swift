//
//  BookDetailQuotesSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailQuotesSection: View {
    @Bindable var book: Book
    let onScanQuote: () -> Void
    let onShareQuote: (BookQuote) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack(alignment: .center) {
                Label(
                    book.safeQuotes.isEmpty ? "Alıntılar" : "Alıntılar (\(book.safeQuotes.count))",
                    systemImage: "quote.opening"
                )
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(AppColors.primaryText)

                Spacer(minLength: 8)

                if !book.safeQuotes.isEmpty {
                    Button(action: onScanQuote) {
                        HStack(spacing: 4) {
                            Image(systemName: "camera.viewfinder")
                            Text("Alıntı Tara")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(AppColors.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(AppColors.primary.opacity(0.12))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            if book.safeQuotes.isEmpty {
                Button(action: onScanQuote) {
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "camera")
                            .font(.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Text("Kamerayla veya elle alıntı ekleyin...")
                            .font(.subheadline)
                            .foregroundStyle(AppColors.secondaryText)
                        Spacer()
                        Image(systemName: "plus.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .padding(AppSpacing.cardPadding)
                    .background(AppColors.card)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.medium)
                }
                .buttonStyle(.plain)
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(book.safeQuotes) { quote in
                        QuoteCardView(
                            quote: quote,
                            bookTitle: book.title,
                            onShareVisualCard: {
                                onShareQuote(quote)
                            }
                        ) {
                            withAnimation {
                                book.quotes?.removeAll(where: { $0.id == quote.id })
                            }
                        }
                    }
                }
            }
        }
    }
}
