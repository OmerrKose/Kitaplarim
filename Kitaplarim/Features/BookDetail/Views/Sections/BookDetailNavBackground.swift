//
//  BookDetailNavBackground.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins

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

enum BookCoverImageSource {
    /// Resolves a book's cover from local `coverImageData` first, falling back to cached/remote `thumbnailURL`.
    @MainActor
    static func image(for book: Book) async -> UIImage? {
        if let data = book.coverImageData, let local = UIImage(data: data), local.isValidCoverImage {
            return local
        }
        guard let url = book.thumbnailURL else { return nil }
        if let cached = ImageCache.shared.memoryCachedImage(for: url), cached.isValidCoverImage {
            return cached
        }
        guard let loaded = await ImageCache.shared.loadOrDownload(from: url), loaded.isValidCoverImage else {
            return nil
        }
        return loaded
    }
}

struct BookDetailBackdropView: View {
    let book: Book
    let blurredCoverImage: UIImage?
    let scrollOffset: CGFloat

    private nonisolated static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    /// Pre-computes a downscaled (max 64px) Gaussian-blurred bitmap off the main thread
    /// so scrolling never triggers a live per-frame `.blur(radius:)` pass.
    nonisolated static func makeBlurredBackdrop(from source: UIImage) -> UIImage? {
        guard source.isValidCoverImage else { return nil }
        let maxDim: CGFloat = 64
        let size = source.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(1.0, maxDim / max(size.width, size.height))
        let targetSize = CGSize(
            width: max(1, (size.width * scale).rounded()),
            height: max(1, (size.height * scale).rounded())
        )

        let rendererFormat = UIGraphicsImageRendererFormat()
        rendererFormat.scale = 1.0
        rendererFormat.opaque = true
        let small = UIGraphicsImageRenderer(size: targetSize, format: rendererFormat).image { _ in
            source.draw(in: CGRect(origin: .zero, size: targetSize))
        }

        guard let ciInput = CIImage(image: small) else { return small }
        let filter = CIFilter.gaussianBlur()
        filter.inputImage = ciInput.clampedToExtent()
        filter.radius = 6.0
        guard let output = filter.outputImage?.cropped(to: ciInput.extent),
              let cgImage = ciContext.createCGImage(output, from: ciInput.extent) else {
            return small
        }
        return UIImage(cgImage: cgImage)
    }

    var body: some View {
        let baseHeight: CGFloat = 420
        let overscroll = max(0, -scrollOffset)
        let overscrollScale = 1.0 + (overscroll / baseHeight)
        let backdropOffsetY = scrollOffset > 0 ? -scrollOffset : 0
        let backdropOpacity = max(0.0, 1.0 - (max(0, scrollOffset) / BookDetailCollapseMath.backdropFadeDistance))

        ZStack {
            BookCoverView.clothColor(for: book.title)
                .opacity(0.35)

            if let blurredCoverImage {
                Image(uiImage: blurredCoverImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: baseHeight)
                    .clipped()
                    .opacity(0.40)
            }

            LinearGradient(
                colors: [Color.black.opacity(0.20), Color.clear],
                startPoint: .top,
                endPoint: .center
            )
        }
        .frame(height: baseHeight)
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
        .scaleEffect(overscrollScale, anchor: .top)
        .offset(y: backdropOffsetY)
        .opacity(backdropOpacity)
        .allowsHitTesting(false)
    }
}
