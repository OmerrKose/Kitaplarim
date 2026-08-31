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
            // Left Accent Gradient Line
            RoundedRectangle(cornerRadius: 2)
                .fill(
                    LinearGradient(
                        colors: [.indigo, .purple],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 4)
                .padding(.vertical, 2)

            VStack(alignment: .leading, spacing: 10) {
                // Header: Quote Icon & Page Badge + Actions
                HStack {
                    Image(systemName: "quote.opening")
                        .font(.headline)
                        .foregroundStyle(.indigo)

                    if let page = quote.pageNumber, page > 0 {
                        Text("Sayfa \(page)")
                            .font(.caption.bold())
                            .foregroundStyle(.indigo)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.indigo.opacity(0.1))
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
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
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
                    .font(.system(.body, design: .serif))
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
                    .background(Color(.tertiarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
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
                            .foregroundStyle(.green)
                            .transition(.opacity)
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color(.separator).opacity(0.4), lineWidth: 1)
        )
    }
}
