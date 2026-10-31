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
                    BookDetailRow(icon: "person.2", label: "Çevirmenler", value: translators.joined(separator: ", "))
                    divider
                }

                if let categories = book.categories, !categories.isEmpty {
                    BookDetailRow(icon: "folder", label: "Kategoriler", value: categories.joined(separator: ", "))
                    divider
                }

                if let tags = book.tags, !tags.isEmpty {
                    BookDetailRow(icon: "tag", label: "Etiketler", value: tags.joined(separator: ", "))
                    divider
                }

                if let series = book.series, !series.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    NavigationLink {
                        SeriesBooksView(seriesName: series)
                    } label: {
                        BookDetailRow(
                            icon: "books.vertical",
                            label: "Seri",
                            value: SeriesOrder.formatDisplay(series: series, seriesNumber: book.seriesNumber),
                            hasNavigation: true
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Serideki tüm kitapları görüntüle")
                    divider
                }

                // MARK: - Publication Info
                if let publisher = book.publisher {
                    BookDetailRow(icon: "building.2", label: "Yayınevi", value: publisher)
                    divider
                }

                if let place = book.publicationPlace {
                    BookDetailRow(icon: "mappin.and.ellipse", label: "Basım Yeri", value: place)
                    divider
                }

                if let date = book.publishedDate {
                    BookDetailRow(icon: "calendar", label: "Yayın Tarihi", value: date)
                    divider
                }

                if let langs = book.languages, !langs.isEmpty {
                    BookDetailRow(icon: "globe", label: "Diller", value: LanguageDisplayName.formattedList(for: langs))
                    divider
                }

                if let pages = book.pageCount {
                    BookDetailRow(icon: "doc.text", label: "Sayfa Sayısı", value: "\(pages)")
                    divider
                }

                if let isbn = book.isbn {
                    BookDetailRow(icon: "barcode", label: "ISBN", value: isbn)
                    divider
                }

                // MARK: - Purchase Info
                if let pDate = book.purchaseDate {
                    BookDetailRow(icon: "cart", label: "Satın Alma", value: pDate.appFormattedMedium)
                    divider
                }

                if let price = book.purchasePrice, let currency = book.purchaseCurrency {
                    BookDetailRow(icon: "banknote", label: "Fiyat", value: "\(currency) \(String(format: "%.2f", price))")
                    divider
                }

                // Added date is always available
                BookDetailRow(icon: "clock", label: "Eklenme Tarihi", value: book.addedDate.appFormattedMedium)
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

}
