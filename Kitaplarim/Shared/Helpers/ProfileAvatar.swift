//
//  ProfileAvatar.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import ImageIO
import UIKit

enum ProfileAvatar {
    /// Shorter side of a stored avatar in pixels; covers the 68 pt settings avatar at 3x.
    nonisolated private static let shortSidePixels: CGFloat = 256
    private static var cache: (base64: String, image: UIImage?)?

    /// Decoded avatar for the stored base64 string, decoded once per distinct string; nil when empty or invalid.
    static func image(from base64: String) -> UIImage? {
        guard !base64.isEmpty else { return nil }
        if let cache, cache.base64 == base64 { return cache.image }
        let image = Data(base64Encoded: base64).flatMap { UIImage(data: $0) }
        cache = (base64, image)
        return image
    }

    /// Downscales picked photo data off the main thread and returns it as base64 JPEG for storage.
    static func encode(_ data: Data) async -> String? {
        await Task.detached(priority: .userInitiated) {
            downscaledJPEG(data)?.base64EncodedString()
        }.value
    }

    /// Thumbnail with the shorter side at `shortSidePixels` (orientation applied), as JPEG.
    nonisolated private static func downscaledJPEG(_ data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? CGFloat,
              let height = properties[kCGImagePropertyPixelHeight] as? CGFloat,
              min(width, height) > 0
        else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            // The limit applies to the longer side.
            kCGImageSourceThumbnailMaxPixelSize: shortSidePixels * max(width, height) / min(width, height),
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: thumbnail).jpegData(compressionQuality: 0.8)
    }
}
