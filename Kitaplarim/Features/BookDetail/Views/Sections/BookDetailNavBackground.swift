//
//  BookDetailNavBackground.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import SwiftUI

enum BookDetailCollapseMath {
    /// Distance over which the hero cover shrinks, fades, and offsets into the nav bar (~1.8× previous 180pt).
    static let coverCollapseDistance: CGFloat = 324.0
    /// Distance over which the backdrop gradient fades out (~1.8× previous 160pt).
    static let backdropFadeDistance: CGFloat = 288.0
    /// Scroll offset at which the navigation bar title and thumbnail begin fading in (~1.8× previous 140pt).
    static let navTitleStartOffset: CGFloat = 252.0
    /// Scroll offset at which the navigation bar title and thumbnail become fully visible (~1.8× previous 180pt).
    static let navTitleEndOffset: CGFloat = 324.0

    static func navTitleProgress(for scrollOffset: CGFloat) -> CGFloat {
        if scrollOffset <= navTitleStartOffset { return 0.0 }
        if scrollOffset >= navTitleEndOffset { return 1.0 }
        return (scrollOffset - navTitleStartOffset) / (navTitleEndOffset - navTitleStartOffset)
    }
}

struct BookDetailProgressiveNavBar: View {
    let progress: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let topInset = proxy.safeAreaInsets.top
            let fadeHeight: CGFloat = 16

            VStack(spacing: 0) {
                AppColors.background
                    .frame(height: topInset)

                LinearGradient(
                    colors: [
                        AppColors.background,
                        AppColors.background.opacity(0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: fadeHeight)
            }
            .frame(width: proxy.size.width)
            .opacity(progress)
            .allowsHitTesting(false)
        }
        .ignoresSafeArea(edges: .top)
    }
}

struct BookDetailBackdropView: View {
    let book: Book
    let decodedCoverImage: UIImage?
    let scrollOffset: CGFloat

    private static let palette: [Color] = [
        Color(red: 0.18, green: 0.24, blue: 0.38), // Deep Indigo
        Color(red: 0.54, green: 0.26, blue: 0.22), // Terracotta
        Color(red: 0.26, green: 0.38, blue: 0.32), // Muted Sage
        Color(red: 0.20, green: 0.32, blue: 0.42), // Slate Teal
        Color(red: 0.44, green: 0.28, blue: 0.22), // Warm Ochre
        Color(red: 0.42, green: 0.24, blue: 0.36), // Dusty Plum
        Color(red: 0.18, green: 0.32, blue: 0.26), // Forest
        Color(red: 0.25, green: 0.25, blue: 0.30)  // Mineral Charcoal
    ]

    static func coverColor(for book: Book) -> Color {
        let text = book.title
        guard !text.isEmpty else { return palette[0] }
        let code = text.utf8.reduce(0) { ($0 &* 31) &+ Int($1) }
        let index = (code % palette.count + palette.count) % palette.count
        return palette[index]
    }

    var body: some View {
        let baseHeight: CGFloat = 420
        let overscroll = max(0, -scrollOffset)
        let backdropHeight = baseHeight + overscroll
        let backdropOffsetY = scrollOffset > 0 ? -scrollOffset : 0
        let backdropOpacity = max(0.0, 1.0 - (max(0, scrollOffset) / BookDetailCollapseMath.backdropFadeDistance))

        ZStack {
            Self.coverColor(for: book)
                .opacity(0.35)

            if let decodedCoverImage {
                Image(uiImage: decodedCoverImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: backdropHeight)
                    .blur(radius: 46)
                    .opacity(0.40)
            }

            LinearGradient(
                colors: [Color.black.opacity(0.20), Color.clear],
                startPoint: .top,
                endPoint: .center
            )
        }
        .frame(height: backdropHeight)
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0.0),
                    .init(color: .black, location: 0.35),
                    .init(color: .black.opacity(0.65), location: 0.65),
                    .init(color: .clear, location: 0.96),
                    .init(color: .clear, location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .offset(y: backdropOffsetY)
        .opacity(backdropOpacity)
        .allowsHitTesting(false)
    }
}
