//
//  BookSearchRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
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
            BookCoverView(
                item: item,
                width: 52,
                height: 76,
                cornerRadius: AppRadius.cover,
                statusRibbon: existingBook?.status
            )
            // ── Metadata ───────────────────────────────────────────────
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(AppTypography.bookTitle)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                    .lineSpacing(1.5)

                if !item.authors.isEmpty {
                    Text(item.authors.joined(separator: ", "))
                        .font(AppTypography.bookAuthor)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }

                infoLine
            }

            Spacer(minLength: 0)

            // ── Durum / Ekle Butonu ────────────────────────────────────
            Menu {
                if let book = existingBook {
                    // Mevcut durum işaretli göster, değiştirme seçenekleri
                    ForEach(ReadingStatus.allCases) { status in
                        Button { onChangeStatus(book, status) } label: {
                            Label {
                                Text(status.localizedKey)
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
                            Label(status.localizedKey, systemImage: status.icon)
                        }
                    }
                }
            } label: {
                statusButtonLabel
            }
            .menuStyle(.button)
            .buttonStyle(.borderless)
        }
        .contentShape(Rectangle()) // Tüm satırın (boşluklar dahil) tıklanabilir olmasını sağlar
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // ── Buton görünümü: eklenmişse durum ikonu, değilse + ──────────────
    @ViewBuilder
    private var statusButtonLabel: some View {
        if let book = existingBook {
            Image(systemName: book.status.icon)
                .font(AppTypography.captionBold)
                .foregroundStyle(book.status.color)
                .frame(width: 32, height: 32)
                .background(book.status.color.opacity(0.15))
                .clipShape(Circle())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityLabel("Okuma durumu: \(book.status.localizedTitle)")
        } else {
            Image(systemName: "plus")
                .font(AppTypography.captionBold)
                .foregroundStyle(AppColors.onPrimaryFill)
                .frame(width: 32, height: 32)
                .background(AppColors.primaryFill)
                .clipShape(Circle())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityLabel("Kütüphaneye ekle")
        }
    }

    // MARK: - Info Line (Genre · Year · Edition · Pages)
    private var infoLine: some View {
        let rawGenre = item.genre ?? item.categories?.first
        let genre = rawGenre?.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasGenre = genre != nil && !genre!.isEmpty
        let year = item.publishedDate.map { String($0.prefix(4)) }
        let hasYear = year != nil && !year!.isEmpty
        let edition = (item.editionCount ?? 1) > 1 ? "\(item.editionCount!) baskı" : nil
        let pages = (item.pageCount ?? 0) > 0 ? "\(item.pageCount!.formatted(.number)) sayfa" : nil

        var segments: [String] = []
        if hasGenre, let genre { segments.append(genre) }
        if hasYear, let year { segments.append(year) }
        if let edition { segments.append(edition) }
        if let pages { segments.append(pages) }

        return HStack(spacing: 5) {
            ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
                Text(segment)
                    .lineLimit(1)
                if index < segments.count - 1 {
                    Text("·")
                }
            }
        }
        .font(AppTypography.caption)
        .foregroundStyle(AppColors.textSecondary)
        .lineLimit(1)
    }
}
