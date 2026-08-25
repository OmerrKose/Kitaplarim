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
    let onDelete: () -> Void

    @State private var copiedToast = false

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            // Header: Quote Icon & Page Number + Delete Button
            HStack {
                Image(systemName: "quote.opening")
                    .font(.title2.bold())
                    .foregroundStyle(.indigo.opacity(0.8))

                if let page = quote.pageNumber, page > 0 {
                    Text("Sayfa \(page)")
                        .font(.caption.bold())
                        .foregroundStyle(.indigo)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.indigo.opacity(0.1))
                        .clipShape(Capsule())
                }

                Spacer()

                // Actions Menu (Copy, Share, Delete)
                Menu {
                    Button {
                        UIPasteboard.general.string = quote.text
                        withAnimation { copiedToast = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            withAnimation { copiedToast = false }
                        }
                    } label: {
                        Label("Metni Kopyala", systemImage: "doc.on.doc")
                    }

                    ShareLink(
                        item: "\"\(quote.text)\"\n\n— \(bookTitle)"
                    ) {
                        Label("Alıntıyı Paylaş", systemImage: "square.and.arrow.up")
                    }

                    Divider()

                    Button(role: .destructive, action: onDelete) {
                        Label("Alıntıyı Sil", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            // Quote Text Body
            Text("“\(quote.text)”")
                .font(.body)
                .italic()
                .lineSpacing(5)
                .foregroundStyle(.primary)

            // Optional Personal Note attached to quote
            if let note = quote.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "note.text")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(8)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            // Footer: Date Added & Copy Feedback Indicator
            HStack {
                Text(quote.dateAdded.formatted(Date.FormatStyle().day().month(.abbreviated).year()))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                Spacer()

                if copiedToast {
                    Label("Kopyalandı!", systemImage: "checkmark")
                        .font(.caption2.bold())
                        .foregroundStyle(.green)
                        .transition(.opacity)
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
        )
    }
}
