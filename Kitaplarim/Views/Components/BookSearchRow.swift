//
//  BookSearchRow.swift
//  Kitaplarim
//

import SwiftUI

struct BookSearchRow: View {
    let item: BookItem
    let existingBook: Book?          // nil → henüz eklenmemiş
    let onAdd: (ReadingStatus) -> Void
    let onChangeStatus: (Book, ReadingStatus) -> Void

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

            // ── Durum / Ekle Butonu ────────────────────────────────────
            Menu {
                if let book = existingBook {
                    // Mevcut durum işaretli göster, değiştirme seçenekleri
                    ForEach(ReadingStatus.allCases) { status in
                        Button { onChangeStatus(book, status) } label: {
                            Label {
                                Text(status.localizedTitle)
                            } icon: {
                                if book.status == status {
                                    Image(systemName: "checkmark")
                                } else {
                                    Image(systemName: status.icon)
                                }
                            }
                        }
                    }
                } else {
                    ForEach(ReadingStatus.allCases) { status in
                        Button { onAdd(status) } label: {
                            Label(status.localizedTitle, systemImage: status.icon)
                        }
                    }
                }
            } label: {
                statusButtonLabel
            }
            .menuStyle(.button)
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // ── Buton görünümü: eklenmişse durum ikonu, değilse + ──────────────
    @ViewBuilder
    private var statusButtonLabel: some View {
        if let book = existingBook {
            Image(systemName: book.status.icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(book.status.color)
                .frame(width: 30, height: 30)
                .background(book.status.color.opacity(0.15))
                .clipShape(Circle())
                .transition(.scale.combined(with: .opacity))
        } else {
            Image(systemName: "plus")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(Color.accentColor)
                .clipShape(Circle())
                .transition(.scale.combined(with: .opacity))
        }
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
