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
        width: CGFloat? = 52,
        height: CGFloat? = 76,
        cornerRadius: CGFloat = 8,
        shadowRadius: CGFloat = 3,
        shadowY: CGFloat = 2
    ) {
        self.imageData = imageData
        self.thumbnailURL = thumbnailURL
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
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color(uiColor: .tertiarySystemFill))
            .overlay {
                Image(systemName: "book.closed")
                    .font(.system(size: (height ?? 60) > 100 ? 32 : 18))
                    .foregroundStyle(Color(uiColor: .secondaryLabel))
            }
    }
}
