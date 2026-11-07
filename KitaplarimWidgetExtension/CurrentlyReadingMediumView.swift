//
//  CurrentlyReadingMediumView.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import WidgetKit

public struct CurrentlyReadingMediumView: View {
    let book: CurrentlyReadingWidgetData

    public init(book: CurrentlyReadingWidgetData) {
        self.book = book
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 14) {
            WidgetCoverThumbnailView(book: book, width: 74, height: 110)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 5, height: 5)
                            Text("ŞU AN OKUNUYOR")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.6)
                                .foregroundStyle(WidgetPalette.accent)
                        }

                        Text(book.title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .lineLimit(2)
                            .foregroundStyle(.primary)

                        Text(book.author)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Text("%\(book.progressPercentage)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(WidgetPalette.accent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(WidgetPalette.accentSoft)
                        .clipShape(Capsule())
                        .fixedSize(horizontal: true, vertical: false)
                }

                Spacer(minLength: 0)

                VStack(spacing: 6) {
                    WidgetProgressBar(progress: book.progress, height: 7)

                    HStack {
                        Text("Sayfa \(book.currentPage) / \(book.totalPages)")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        if book.totalPages > book.currentPage {
                            Text("\(book.totalPages - book.currentPage) sayfa kaldı")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(15)
        .containerBackground(for: .widget) {
            WidgetPalette.paperBackground
        }
    }
}
