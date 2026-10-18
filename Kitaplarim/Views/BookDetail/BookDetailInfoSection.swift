//
//  BookDetailInfoSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailInfoSection: View {
    let book: Book

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Label("Kitap Künyesi", systemImage: "info.circle.fill")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(AppColors.primaryText)
            VStack(spacing: 0) {
                // MARK: - Classification & People
                if let translators = book.translators, !translators.isEmpty {
                    detailRow(icon: "person.2", label: "Çevirmenler", value: translators.joined(separator: ", "))
                    divider
                }

                if let categories = book.categories, !categories.isEmpty {
                    detailRow(icon: "folder", label: "Kategoriler", value: categories.joined(separator: ", "))
                    divider
                }

                if let tags = book.tags, !tags.isEmpty {
                    detailRow(icon: "tag", label: "Etiketler", value: tags.joined(separator: ", "))
                    divider
                }

                if let series = book.series {
                    let seriesVal = [series, book.seriesNumber].compactMap { $0 }.joined(separator: " #")
                    detailRow(icon: "books.vertical", label: "Seri", value: seriesVal)
                    divider
                }

                // MARK: - Publication Info
                if let publisher = book.publisher {
                    detailRow(icon: "building.2", label: "Yayınevi", value: publisher)
                    divider
                }

                if let place = book.publicationPlace {
                    detailRow(icon: "mappin.and.ellipse", label: "Basım Yeri", value: place)
                    divider
                }

                if let date = book.publishedDate {
                    detailRow(icon: "calendar", label: "Yayın Tarihi", value: date)
                    divider
                }

                if let langs = book.languages, !langs.isEmpty {
                    detailRow(icon: "globe", label: "Diller", value: langs.joined(separator: ", "))
                    divider
                }

                if let pages = book.pageCount {
                    detailRow(icon: "doc.text", label: "Sayfa Sayısı", value: "\(pages)")
                    divider
                }

                if let isbn = book.isbn {
                    detailRow(icon: "barcode", label: "ISBN", value: isbn)
                    divider
                }

                // MARK: - Purchase Info
                if let pDate = book.purchaseDate {
                    detailRow(icon: "cart", label: "Satın Alma", value: pDate.appFormattedMedium)
                    divider
                }

                if let price = book.purchasePrice, let currency = book.purchaseCurrency {
                    detailRow(icon: "banknote", label: "Fiyat", value: "\(currency) \(String(format: "%.2f", price))")
                    divider
                }

                // Added date is always available
                detailRow(icon: "clock", label: "Eklenme Tarihi", value: book.addedDate.appFormattedMedium)
            }
            .background(AppColors.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
            .appSubtleBorder(radius: AppRadius.large)
            .appShadow(AppShadow.subtle)
        }
    }

    private var divider: some View {
        Divider()
            .padding(.leading, 46)
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(AppColors.primary.opacity(0.10))
                    .frame(width: 28, height: 28)
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.primary)
            }

            Text(label)
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)
                .frame(width: 105, alignment: .leading)

            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppColors.primaryText)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, AppSpacing.cardPadding)
        .padding(.vertical, 11)
    }
}
