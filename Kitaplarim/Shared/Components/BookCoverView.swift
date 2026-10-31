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
    var cornerRadius: CGFloat = AppRadius.small
    var shadowRadius: CGFloat = 3
    var shadowY: CGFloat = 2

    // Convenience Initializer for SwiftData Book model
    init(
        book: Book,
        width: CGFloat? = 52,
        height: CGFloat? = 76,
        cornerRadius: CGFloat = AppRadius.small,
        shadowRadius: CGFloat = 3,
        shadowY: CGFloat = 2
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
    }

    // Convenience Initializer for Search / Scanned BookItem
    init(
        item: BookItem,
        width: CGFloat? = 52,
        height: CGFloat? = 76,
        cornerRadius: CGFloat = 8,
        shadowRadius: CGFloat = 3,
        shadowY: CGFloat = 2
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
    }

    // Generic direct initializer
    init(
        imageData: Data?,
        thumbnailURL: URL?,
        title: String? = nil,
        author: String? = nil,
        width: CGFloat? = 52,
        height: CGFloat? = 76,
        cornerRadius: CGFloat = 8,
        shadowRadius: CGFloat = 3,
        shadowY: CGFloat = 2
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
    }
    var body: some View {
        Group {
            if let data = imageData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if let url = thumbnailURL {
                CachedAsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    placeholderView
                }
            } else {
                placeholderView
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .shadow(
            color: shadowRadius > 0 ? .black.opacity(0.16) : .clear,
            radius: shadowRadius,
            x: 0,
            y: shadowY
        )
    }

    private var placeholderView: some View {
        let h = height ?? 76
        let baseColor = bookClothColor

        return ZStack {
            // Cloth-bound book texture background
            baseColor

            // Spine binding crease on left edge
            HStack(spacing: 0) {
                LinearGradient(
                    colors: [Color.black.opacity(0.35), Color.black.opacity(0.08), Color.white.opacity(0.12), Color.clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: max(4, (width ?? 52) * 0.08))
                Spacer()
            }

            // Typographic Monogram / Title Layout
            if h >= 110, let t = title, !t.isEmpty {
                VStack(spacing: 6) {
                    Spacer(minLength: 4)

                    Text(t)
                        .font(.system(h > 150 ? .subheadline : .caption, design: .serif).bold())
                        .foregroundStyle(.white.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .padding(.horizontal, 6)

                    Rectangle()
                        .fill(Color.white.opacity(0.25))
                        .frame(width: 24, height: 1)

                    if let a = author, !a.isEmpty {
                        Text(a)
                            .font(.system(size: h > 150 ? 10 : 8, weight: .medium, design: .serif))
                            .foregroundStyle(.white.opacity(0.72))
                            .lineLimit(1)
                            .padding(.horizontal, 4)
                    }

                    Spacer(minLength: 4)
                }
                .padding(4)
            } else if let t = title, !t.isEmpty {
                let initial = String(t.prefix(1)).uppercased()
                Text(initial)
                    .font(.system(size: max(16, h * 0.38), weight: .bold, design: .serif))
                    .foregroundStyle(.white.opacity(0.9))
            } else {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: h > 100 ? 32 : 18))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
        )
    }

    private var bookClothColor: Color {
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
