//
//  BookCoverView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import SwiftUI

struct BookCoverView: View {
    let imageData: Data?
    let thumbnailURL: URL?
    var title: String? = nil
    var author: String? = nil
    var width: CGFloat? = 52
    var height: CGFloat? = 76
    var cornerRadius: CGFloat = AppRadius.cover
    var shadowRadius: CGFloat = AppShadow.card.radius
    var shadowY: CGFloat = AppShadow.card.y
    var statusRibbon: ReadingStatus? = nil

    // Convenience Initializer for SwiftData Book model
    init(
        book: Book,
        width: CGFloat? = 52,
        height: CGFloat? = 76,
        cornerRadius: CGFloat = AppRadius.cover,
        shadowRadius: CGFloat = AppShadow.card.radius,
        shadowY: CGFloat = AppShadow.card.y,
        statusRibbon: ReadingStatus? = nil
    ) {
        self.imageData = book.coverImageData
        self.thumbnailURL = book.thumbnailURL
        self.title = book.title
        self.author = book.authors.first
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius
        self.shadowRadius = shadowRadius
        self.shadowY = shadowY
        self.statusRibbon = statusRibbon
    }

    // Convenience Initializer for Search / Scanned BookItem
    init(
        item: BookItem,
        width: CGFloat? = 52,
        height: CGFloat? = 76,
        cornerRadius: CGFloat = AppRadius.cover,
        shadowRadius: CGFloat = AppShadow.card.radius,
        shadowY: CGFloat = AppShadow.card.y,
        statusRibbon: ReadingStatus? = nil
    ) {
        self.imageData = nil
        self.thumbnailURL = item.thumbnailURL
        self.title = item.title
        self.author = item.authors.first
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius
        self.shadowRadius = shadowRadius
        self.shadowY = shadowY
        self.statusRibbon = statusRibbon
    }

    // Generic direct initializer
    init(
        imageData: Data?,
        thumbnailURL: URL?,
        title: String? = nil,
        author: String? = nil,
        width: CGFloat? = 52,
        height: CGFloat? = 76,
        cornerRadius: CGFloat = AppRadius.cover,
        shadowRadius: CGFloat = AppShadow.card.radius,
        shadowY: CGFloat = AppShadow.card.y,
        statusRibbon: ReadingStatus? = nil
    ) {
        self.imageData = imageData
        self.thumbnailURL = thumbnailURL
        self.title = title
        self.author = author
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius
        self.shadowRadius = shadowRadius
        self.shadowY = shadowY
        self.statusRibbon = statusRibbon
    }
    var body: some View {
        coverContent
            .overlay(spineOverlay)
            .overlay(ribbonOverlay)
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(
                color: shadowRadius > 0 ? AppShadow.card.color : .clear,
                radius: shadowRadius,
                x: 0,
                y: shadowY
            )
    }

    @ViewBuilder
    private var coverContent: some View {
        if let data = imageData, let uiImage = UIImage(data: data), uiImage.isValidCoverImage {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .accessibilityLabel(title ?? "Kitap kapağı")
        } else if let url = thumbnailURL {
            CachedAsyncImage(url: url) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .accessibilityLabel(title ?? "Kitap kapağı")
            } placeholder: {
                placeholderView
            }
        } else {
            placeholderView
        }
    }

    private var spineOverlay: some View {
        let spineWidth = max(4.0, min(5.0, (width ?? 52) * 0.08))
        return HStack(spacing: 0) {
            LinearGradient(
                colors: [
                    Color.black.opacity(0.35),
                    Color.black.opacity(0.08),
                    Color.white.opacity(0.15),
                    Color.clear
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: spineWidth)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var ribbonOverlay: some View {
        if let status = statusRibbon {
            let w = width ?? 52
            let ribbonWidth = min(max(9.0, round(w * (11.0 / 52.0))), 16.0)
            let ribbonHeight = round(ribbonWidth * (20.0 / 11.0))

            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    BookmarkRibbonShape()
                        .fill(status.color)
                        .overlay(
                            BookmarkRibbonShape()
                                .stroke(AppColors.card, lineWidth: 1)
                        )
                        .frame(width: ribbonWidth, height: ribbonHeight)
                        .shadow(color: Color.black.opacity(0.25), radius: 1.5, x: 0, y: 1)
                        .padding(.trailing, 6)
                }
                Spacer(minLength: 0)
            }
            .accessibilityHidden(true)
        }
    }

    private var placeholderView: some View {
        let h = height ?? 76
        let baseColor = bookClothColor
        let foil = AppColors.brass

        return ZStack {
            // Cloth-bound book texture background
            baseColor

            // Typographic Gold-Foil Layout (T-29 "Cilt ve raf")
            if h >= 110, let t = title, !t.isEmpty {
                VStack(spacing: 6) {
                    Spacer(minLength: 6)

                    Text(t)
                        .font(AppTypography.literata(.bold, size: h > 150 ? 15 : 12))
                        .foregroundStyle(foil)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .padding(.horizontal, 10)

                    Rectangle()
                        .fill(foil.opacity(0.45))
                        .frame(width: 24, height: 0.75)

                    if let a = author, !a.isEmpty {
                        Text(a)
                            .font(AppTypography.literata(.semiBoldItalic, size: h > 150 ? 11 : 9))
                            .foregroundStyle(foil.opacity(0.85))
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                    }

                    Spacer(minLength: 6)
                }
                .padding(6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(
                    RoundedRectangle(cornerRadius: max(2, cornerRadius - 2), style: .continuous)
                        .stroke(foil.opacity(0.65), lineWidth: 0.5)
                        .padding(4)
                )
            } else if let t = title, !t.isEmpty {
                let initial = String(t.prefix(1)).uppercased()
                VStack(spacing: 0) {
                    // Top double brass spine bands
                    VStack(spacing: 2) {
                        Rectangle().fill(foil.opacity(0.75)).frame(height: 1)
                        Rectangle().fill(foil.opacity(0.45)).frame(height: 1)
                    }
                    .padding(.top, 5)
                    .padding(.horizontal, 5)

                    Spacer(minLength: 2)

                    Text(initial)
                        .font(AppTypography.literata(.bold, size: max(14, h * 0.34)))
                        .foregroundStyle(foil)

                    Spacer(minLength: 2)

                    // Bottom double brass spine bands
                    VStack(spacing: 2) {
                        Rectangle().fill(foil.opacity(0.45)).frame(height: 1)
                        Rectangle().fill(foil.opacity(0.75)).frame(height: 1)
                    }
                    .padding(.bottom, 5)
                    .padding(.horizontal, 5)
                }
            } else {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: h > 100 ? 32 : 18))
                    .foregroundStyle(foil.opacity(0.85))
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
        )
        .accessibilityHidden(true)
    }

    private var bookClothColor: Color {
        Self.clothColor(for: title)
    }

    /// Single source of truth for deterministic bookcloth colors (T-29 K-3).
    static func clothColor(for title: String?) -> Color {
        let palette: [Color] = [
            Color(red: 0.18, green: 0.24, blue: 0.38), // Deep Indigo
            Color(red: 0.54, green: 0.26, blue: 0.22), // Terracotta
            Color(red: 0.26, green: 0.38, blue: 0.32), // Muted Sage
            Color(red: 0.20, green: 0.32, blue: 0.42), // Slate Teal
            Color(red: 0.44, green: 0.28, blue: 0.22), // Warm Ochre
            Color(red: 0.42, green: 0.24, blue: 0.36), // Dusty Plum
            Color(red: 0.18, green: 0.32, blue: 0.26), // Forest
            Color(red: 0.25, green: 0.25, blue: 0.30)  // Mineral Charcoal
        ]
        guard let text = title, !text.isEmpty else {
            return palette[0]
        }
        let code = text.utf8.reduce(0) { ($0 &* 31) &+ Int($1) }
        let index = (code % palette.count + palette.count) % palette.count
        return palette[index]
    }
}
