//
//  LibraryBookCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.03.2026.
//

import SwiftUI

/// A fixed-size Netflix-style poster card for the library grid view.
struct LibraryBookCard: View {
    let book: Book

    private let coverHeight: CGFloat = 160

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // ─── Cover with gradient + badge ─────────────────────
            ZStack(alignment: .bottomLeading) {
                coverImage
                    .frame(maxWidth: .infinity)
                    .frame(height: coverHeight)
                    .clipped()

                // Dark gradient at bottom so badge always readable
                LinearGradient(
                    colors: [.clear, .black.opacity(0.55)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                // Status badge overlaid on lower-left of cover
                statusBadge(for: book.status)
                    .padding(7)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)

            // ─── Title & Author ───────────────────────────────────
            VStack(alignment: .leading, spacing: 2) {
                Text(book.title)
                    .font(.caption.bold())
                    .lineLimit(2)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let author = book.authors.first {
                    Text(author)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(" ").font(.caption2)
                }
            }
            .padding(.top, 6)
            .padding(.horizontal, 2)
            // Fixed height text area — short-title cards same height as long ones
            .frame(height: 52, alignment: .top)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Cover

    @ViewBuilder
    private var coverImage: some View {
        if let data = book.coverImageData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage).resizable().aspectRatio(contentMode: .fill)
        } else if let url = book.thumbnailURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let img): img.resizable().aspectRatio(contentMode: .fill)
                default: placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        Rectangle()
            .foregroundStyle(Color(uiColor: .tertiarySystemFill))
            .overlay {
                Image(systemName: "book.closed")
                    .foregroundStyle(.gray.opacity(0.6))
                    .font(.title)
            }
    }

    // MARK: - Status Badge (white text on semi-transparent colored pill)

    @ViewBuilder
    private func statusBadge(for status: ReadingStatus) -> some View {
        HStack(spacing: 3) {
            Image(systemName: statusIcon(for: status)).font(.system(size: 8, weight: .bold))
            Text(LocalizedStringKey(status.rawValue)).font(.system(size: 9, weight: .bold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 7).padding(.vertical, 3)
        .background(statusColor(status).opacity(0.85))
        .clipShape(Capsule())
    }

    private func statusIcon(for status: ReadingStatus) -> String {
        switch status {
        case .wantToRead: return "bookmark.fill"
        case .reading:    return "book.fill"
        case .read:       return "checkmark.circle.fill"
        }
    }

    private func statusColor(_ status: ReadingStatus) -> Color {
        switch status {
        case .wantToRead: return .orange
        case .reading:    return .blue
        case .read:       return .green
        }
    }
}
