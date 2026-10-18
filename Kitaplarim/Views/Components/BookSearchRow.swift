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
            BookCoverView(item: item, width: 52, height: 76, cornerRadius: 8)

            // ── Metadata ───────────────────────────────────────────────
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(AppTypography.subheadlineBold)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)

                if !item.authors.isEmpty {
                    Text(item.authors.joined(separator: ", "))
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    if let genre = item.genre {
                        Text(genre)
                            .font(AppTypography.captionSmall.bold())
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .foregroundStyle(AppColors.accent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(AppColors.accent.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    if let year = item.publishedDate?.prefix(4) {
                        Text(String(year))
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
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
                .foregroundStyle(AppColors.onPrimary)
                .frame(width: 32, height: 32)
                .background(AppColors.accent)
                .clipShape(Circle())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityLabel("Kütüphaneye ekle")
        }
    }
}
