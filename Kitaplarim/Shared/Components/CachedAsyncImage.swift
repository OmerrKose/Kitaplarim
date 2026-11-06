//
//  CachedAsyncImage.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI

struct CachedAsyncImage<Content: View, Placeholder: View>: View {
    let url: URL?
    @ViewBuilder let content: (Image) -> Content
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var image: UIImage?
    @State private var isLoading = false

    init(
        url: URL?,
        @ViewBuilder content: @escaping (Image) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.url = url
        self.content = content
        self.placeholder = placeholder
        if let url, let cached = ImageCache.shared.memoryCachedImage(for: url), cached.isValidCoverImage {
            _image = State(initialValue: cached)
        }
    }

    var body: some View {
        Group {
            if let image = image, image.isValidCoverImage {
                content(Image(uiImage: image))
            } else {
                placeholder()
            }
        }
        .task(id: url) { // Reload if URL changes
            await loadImage()
        }
    }

    private func loadImage() async {
        guard let url = url else { return }
        if let image, image.isValidCoverImage { return } // Already loaded from memory in init

        // 1. Check synchronous fast memory cache
        if let cached = ImageCache.shared.memoryCachedImage(for: url), cached.isValidCoverImage {
            self.image = cached
            return
        }

        isLoading = true

        // 2. Load from disk or network with in-flight request deduplication
        let loaded = await ImageCache.shared.loadOrDownload(from: url)
        if !Task.isCancelled {
            if let loaded, loaded.isValidCoverImage {
                self.image = loaded
            } else {
                self.image = nil
            }
            self.isLoading = false
        }
    }
}
