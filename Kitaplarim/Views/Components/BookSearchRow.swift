//
//  BookSearchRow.swift
//  Kitaplarim
//

import SwiftUI

struct BookSearchRow: View {
    let item: BookItem
    let onAdd: (ReadingStatus) -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 14) {

            // ── Cover ──────────────────────────────────────────────────
            Group {
                if let url = item.thumbnailURL {
                    CachedAsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        coverPlaceholder
                    }
                } else {
                    coverPlaceholder
                }
            }
            .frame(width: 52, height: 76)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 4, x: 0, y: 2)

            // ── Metadata ───────────────────────────────────────────────
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                if !item.authors.isEmpty {
                    Text(item.authors.joined(separator: ", "))
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    if let genre = item.genre {
                        Text(genre)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.indigo)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(.indigo.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    if let year = item.publishedDate?.prefix(4) {
                        Text(String(year))
                            .font(.system(size: 12))
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            Spacer(minLength: 0)

            // ── Add Button ─────────────────────────────────────────────
            Menu {
                ForEach(ReadingStatus.allCases) { status in
                    Button { onAdd(status) } label: {
                        Label(status.rawValue, systemImage: status.icon)
                    }
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Color.accentColor)
                    .clipShape(Circle())
            }
            .menuStyle(.button)
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var coverPlaceholder: some View {
        Rectangle()
            .foregroundStyle(Color(uiColor: .tertiarySystemFill))
            .overlay {
                Image(systemName: "book.closed")
                    .foregroundStyle(Color(uiColor: .secondaryLabel))
                    .font(.system(size: 18))
            }
    }
}
