//
//  LibraryShelfStripView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.12.2026.
//

import SwiftUI

/// Horizontal bookshelf strip of tactile book spines (T-29 "Cilt ve raf").
struct LibraryShelfStripView: View {
    let books: [Book]
    let onSelectBook: (Book) -> Void

    private var shelfBooks: [Book] {
        Array(books.sorted { $0.addedDate > $1.addedDate }.prefix(20))
    }

    var body: some View {
        let items = shelfBooks
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Raf")
                        .font(AppTypography.cardTitle)
                        .foregroundStyle(AppColors.textPrimary)
                    Spacer()
                    Text("\(items.count) cilt")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textTertiary)
                        .monospacedDigit()
                }
                .padding(.horizontal, AppSpacing.md)

                VStack(spacing: 0) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .bottom, spacing: 3) {
                            ForEach(items) { book in
                                ShelfSpineView(book: book) {
                                    onSelectBook(book)
                                }
                            }
                        }
                        .padding(.horizontal, AppSpacing.md)
                        .padding(.top, 6)
                    }

                    // 2 pt shelf ledge line grounding all spines
                    Rectangle()
                        .fill(AppColors.textPrimary)
                        .frame(height: 2)
                        .padding(.horizontal, AppSpacing.md)
                }
            }
        }
    }
}

private struct ShelfSpineView: View {
    let book: Book
    let onTap: () -> Void

    private var spineWidth: CGFloat {
        let pages = CGFloat(book.pageCount ?? 240)
        return min(28, max(14, (pages / 12.0).rounded()))
    }

    private var spineHeight: CGFloat {
        let tiers: [CGFloat] = [96, 104, 112]
        let hash = book.title.utf8.reduce(0) { ($0 &* 31) &+ Int($1) }
        return tiers[abs(hash) % tiers.count]
    }

    private var spineColor: Color {
        BookCoverView.clothColor(for: book.title)
    }

    private var accessibilityText: String {
        if let author = book.authors.first, !author.isEmpty {
            return "\(book.title), \(author)"
        }
        return book.title
    }

    var body: some View {
        Button(action: onTap) {
            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                .fill(spineColor)
                .frame(width: spineWidth, height: spineHeight)
                .overlay {
                    // Subtle cloth highlight & spine shadow
                    HStack(spacing: 0) {
                        Rectangle()
                            .fill(Color.white.opacity(0.14))
                            .frame(width: 1.5)
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(Color.black.opacity(0.22))
                            .frame(width: 2)
                    }
                }
                .overlay {
                    // Top & bottom gold-foil spine bands
                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(AppColors.brass.opacity(0.65))
                            .frame(height: 1)
                            .padding(.top, 6)
                            .padding(.horizontal, 2)
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(AppColors.brass.opacity(0.65))
                            .frame(height: 1)
                            .padding(.bottom, 6)
                            .padding(.horizontal, 2)
                    }
                }
                .overlay {
                    // Vertical Literata title in gold foil (overlay so unrotated width doesn't expand spine)
                    Text(book.title)
                        .font(.custom("Literata-SemiBold", size: spineWidth >= 22 ? 10 : 8.5))
                        .foregroundStyle(AppColors.brass)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(width: spineHeight - 18, height: spineWidth - 4, alignment: .center)
                        .rotationEffect(.degrees(-90))
                }
                .clipShape(RoundedRectangle(cornerRadius: 2.5, style: .continuous))
        }
        .buttonStyle(ShelfSpineButtonStyle())
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("Kitap detayını aç")
    }
}

private struct ShelfSpineButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .offset(y: configuration.isPressed && !reduceMotion ? -4 : 0)
            .animation(
                AppAnimation.adaptive(AppAnimation.press, reduceMotion: reduceMotion),
                value: configuration.isPressed
            )
    }
}
