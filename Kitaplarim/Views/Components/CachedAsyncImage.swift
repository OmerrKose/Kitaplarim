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

    var body: some View {
        Group {
            if let image = image {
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
        if image != nil { return } // Already loaded

        // 1. Check Memory Cache (Fast, Synchronous but actor call needs await in this context though memory cache accessor itself doesn't need to block long)
        if let cachedImage = await ImageCache.shared.image(for: url) {
            self.image = cachedImage
            return
        }

        isLoading = true

        // 2. Check Disk Cache (Async)
        if let diskImage = await ImageCache.shared.loadFromDisk(for: url) {
            // Check cancellation
            if Task.isCancelled { return }

            // Populate memory cache
            await ImageCache.shared.insert(diskImage, for: url)
            await MainActor.run {
                self.image = diskImage
                self.isLoading = false
            }
            return
        }

        // 3. Download (Network)
        do {
            // Check cancellation
            if Task.isCancelled { return }

            let (data, _) = try await URLSession.shared.data(from: url)

            // Check cancellation
            if Task.isCancelled { return }

            if let uiImage = UIImage(data: data) {
                await ImageCache.shared.insert(uiImage, for: url)
                await MainActor.run {
                    self.image = uiImage
                    self.isLoading = false
                }
            } else {
                await MainActor.run { self.isLoading = false }
            }
        } catch {
            if !Task.isCancelled {
                #if DEBUG
                print("Failed to load image: \(error.localizedDescription)")
                #endif
            }
            await MainActor.run { self.isLoading = false }
        }
    }
}
