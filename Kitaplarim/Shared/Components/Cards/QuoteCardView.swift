//
//  QuoteCardView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import SwiftUI

struct QuoteCardView: View {
    let quote: BookQuote
    let bookTitle: String
    var onShareVisualCard: (() -> Void)? = nil
    let onDelete: () -> Void

    @State private var copiedToast = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Left Accent Line
            RoundedRectangle(cornerRadius: AppRadius.xs, style: .continuous)
                .fill(AppColors.accent)
                .frame(width: 4)
                .padding(.vertical, 2)

            VStack(alignment: .leading, spacing: 10) {
                // Header: Quote Icon & Page Badge + Actions
                HStack {
                    Image(systemName: "quote.opening")
                        .font(.headline)
                        .foregroundStyle(AppColors.accent)

                    if let page = quote.pageNumber, page > 0 {
                        Text("Sayfa \(page)")
                            .font(.caption.bold())
                            .foregroundStyle(AppColors.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(AppColors.accent.opacity(0.1))
                            .clipShape(Capsule())
                    }

                    Spacer()

                    // Actions Menu (Copy, Share, Delete)
                    Menu {
                        if let onShareVisualCard {
                            Button(action: onShareVisualCard) {
                                Label("Görsel Kart Olarak Paylaş (Story)", systemImage: "sparkles.rectangle.stack")
                            }
                        }

                        Button {
                            UIPasteboard.general.string = quote.text
                            withAnimation { copiedToast = true }
                            Task { @MainActor in
                                try? await Task.sleep(for: .seconds(2))
                                withAnimation { copiedToast = false }
                            }
                        } label: {
                            Label("Metni Kopyala", systemImage: "doc.on.doc")
                        }

                        ShareLink(
                            item: "\"\(quote.text)\"\n\n— \(bookTitle)"
                        ) {
                            Label("Metin Olarak Paylaş", systemImage: "square.and.arrow.up")
                        }

                        Divider()

                        Button(role: .destructive, action: onDelete) {
                            Label("Sil", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)
                            .frame(width: 24, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                // Quote Text Body with Serif Typography
                Text("“\(quote.text)”")
                    .font(AppTypography.literata(.semiBold, size: 17, relativeTo: .body))
                    .lineSpacing(5)
                    .foregroundStyle(.primary)

                // Optional Note attached to quote
                if let note = quote.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "note.text")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(AppColors.secondarySurface)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous))
                }

                // Footer: Date & Copy Toast Status
                HStack {
                    Text(quote.dateAdded.formatted(Date.FormatStyle().day().month(.abbreviated).year()))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    Spacer()

                    if copiedToast {
                        Label("Kopyalandı", systemImage: "checkmark")
                            .font(.caption2.bold())
                            .foregroundStyle(AppColors.success)
                            .transition(.opacity)
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .fill(AppColors.secondarySurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .stroke(Color(.separator).opacity(0.4), lineWidth: 1)
        )
    }
}
