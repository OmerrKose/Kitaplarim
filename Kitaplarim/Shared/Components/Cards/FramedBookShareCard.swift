//
//  FramedBookShareCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct FramedBookShareCard: View {
    let book: Book
    let theme: ShareCardTheme
    let layout: BookCardLayoutStyle
    let profileName: String

    init(book: Book, theme: ShareCardTheme, layout: BookCardLayoutStyle, profileName: String) {
        self.book = book
        self.theme = theme
        self.layout = layout
        self.profileName = profileName
    }

    public var body: some View {
        ZStack {
            LinearGradient(
                colors: theme.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Elegant subtle vignette overlay
            RadialGradient(
                colors: [Color.clear, Color.black.opacity(theme.isLight ? 0.04 : 0.2)],
                center: .center,
                startRadius: 100,
                endRadius: 260
            )

            VStack(spacing: layout == .compact ? 12 : 14) {
                // Header badge
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: book.status.icon)
                        Text(book.status.localizedKey)
                    }
                    .font(.caption2.bold())
                    .foregroundStyle(theme.badgeForeground)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(theme.badgeBackground)
                    .clipShape(Capsule())

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: layout.icon)
                        Text(layout.rawValue)
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(theme.secondaryTextColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.badgeBackground)
                    .clipShape(Capsule())
                }

                Spacer(minLength: 0)

                if layout == .standard {
                    // Standard / Classic Layout: Balanced cover with full details
                    BookCoverView(
                        book: book,
                        width: 122,
                        height: 182,
                        cornerRadius: AppRadius.sm,
                        shadowRadius: 18,
                        shadowY: 8
                    )

                    VStack(spacing: 5) {
                        Text(book.title)
                            .font(.system(size: 20, weight: .bold, design: .serif))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.textColor)
                            .lineLimit(2)
                            .padding(.horizontal, 4)

                        if !book.authors.isEmpty {
                            Text(book.authors.joined(separator: ", "))
                                .font(.system(size: 13, weight: .medium, design: .serif))
                                .foregroundStyle(theme.secondaryTextColor)
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                        }

                        if let rating = book.rating, rating > 0 {
                            StarRatingDisplayView(
                                rating: rating,
                                font: .caption2,
                                unselectedColor: theme.secondaryTextColor.opacity(0.3)
                            )
                            .padding(.top, 2)
                        } else if let pages = book.pageCount, pages > 0 {
                            Text("\(pages) sayfa")
                                .font(.caption2)
                                .foregroundStyle(theme.secondaryTextColor)
                                .padding(.top, 2)
                        }
                    }
                } else {
                    // Compact Layout: Smaller cover, expanded metadata chips
                    HStack(spacing: 16) {
                        BookCoverView(
                            book: book,
                            width: 84,
                            height: 126,
                            cornerRadius: AppRadius.cover,
                            shadowRadius: 10,
                            shadowY: 4
                        )

                        VStack(alignment: .leading, spacing: 6) {
                            Text(book.title)
                                .font(.system(size: 16, weight: .bold, design: .serif))
                                .foregroundStyle(theme.textColor)
                                .lineLimit(2)

                            if !book.authors.isEmpty {
                                Text(book.authors.joined(separator: ", "))
                                    .font(.system(size: 12, weight: .medium, design: .serif))
                                    .foregroundStyle(theme.secondaryTextColor)
                                    .lineLimit(1)
                            }

                            if let pages = book.pageCount, pages > 0 {
                                HStack(spacing: 4) {
                                    Image(systemName: "book.pages")
                                    Text("\(pages) sayfa")
                                }
                                .font(.caption2)
                                .foregroundStyle(theme.secondaryTextColor)
                            }

                            if let rating = book.rating, rating > 0 {
                                HStack(spacing: 3) {
                                    Image(systemName: "star.fill")
                                        .foregroundStyle(.orange)
                                    Text("\(rating)/5")
                                        .font(.caption2.bold())
                                        .foregroundStyle(theme.textColor)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                }

                Spacer(minLength: 0)

                // Footer branding
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(profileName.isEmpty ? "Kitaplarım" : profileName)
                            .font(.system(size: 10, weight: .bold, design: .serif))
                            .foregroundStyle(theme.secondaryTextColor)
                        Text("kitaplarim.app")
                            .font(.system(size: 8))
                            .foregroundStyle(theme.secondaryTextColor.opacity(0.6))
                    }
                    Spacer()
                    Image(systemName: "books.vertical.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(theme.secondaryTextColor)
                }
            }
            .padding(20)
        }
    }
}
