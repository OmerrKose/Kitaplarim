//
//  CurrentlyReadingSmallView.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import WidgetKit

public struct CurrentlyReadingSmallView: View {
    let book: CurrentlyReadingWidgetData

    public init(book: CurrentlyReadingWidgetData) {
        self.book = book
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Top Row: Cover on Left + Percentage Badge on Right
            HStack(alignment: .top, spacing: 10) {
                WidgetCoverThumbnailView(book: book, width: 44, height: 64)

                Spacer(minLength: 0)

                Text("%\(book.progressPercentage)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(WidgetPalette.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(WidgetPalette.accentSoft)
                    .clipShape(Capsule())
            }

            Spacer(minLength: 0)

            // Bottom Section: Full-width Title, Author & Sculpted Progress Bar
            VStack(alignment: .leading, spacing: 5) {
                Text(book.title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .lineLimit(2)
                    .lineSpacing(1)
                    .foregroundStyle(.primary)

                Text(book.author)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                WidgetProgressBar(progress: book.progress, height: 6)
                    .padding(.top, 1)

                HStack {
                    Text("Sayfa \(book.currentPage) / \(book.totalPages)")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                }
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            WidgetPalette.paperBackground
        }
    }
}
