//
//  WidgetCoverCacheService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import UIKit

public final class WidgetCoverCacheService: Sendable {
    public static let shared = WidgetCoverCacheService()

    public var coversDirectoryURL: URL? {
        WidgetSharedKeys.coversDirectoryURL
    }

    public init() {}

    /// Ensures the cover for a book is cached as a JPEG file in the shared App Group directory.
    /// Returns the cached filename if available immediately, or nil if an asynchronous download was initiated.
    @MainActor
    public func cacheCover(
        bookId: UUID,
        coverImageData: Data?,
        thumbnailURL: URL?,
        onAsyncCached: (@Sendable @MainActor (String) -> Void)? = nil
    ) -> String? {
        guard let coversDir = coversDirectoryURL else { return nil }

        let filename = WidgetSharedKeys.coverFilename(for: bookId)
        let targetURL = coversDir.appendingPathComponent(filename)

        // 1. Already exists on disk
        if FileManager.default.fileExists(atPath: targetURL.path) {
            return filename
        }

        // 2. Direct coverImageData available on the Book
        if let coverImageData {
            do {
                try coverImageData.write(to: targetURL)
                return filename
            } catch {
                AppLog.widget.error("Failed writing coverImageData: \(error.localizedDescription, privacy: .public)")
            }
        }

        // 3. Thumbnail URL available
        guard let thumbnailURL else { return nil }

        // Check memory cache first
        if let cachedImg = ImageCache.shared.memoryCachedImage(for: thumbnailURL),
           let jpegData = cachedImg.jpegData(compressionQuality: 0.82) {
            try? jpegData.write(to: targetURL)
            return filename
        }

        // Download asynchronously off main thread
        Task.detached(priority: .utility) {
            if let img = await ImageCache.shared.loadOrDownload(from: thumbnailURL),
               let jpegData = img.jpegData(compressionQuality: 0.82) {
                try? jpegData.write(to: targetURL)
                if let onAsyncCached {
                    await onAsyncCached(filename)
                }
            }
        }

        return nil
    }
}
