//
//  DocumentThumbnailProvider.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import PDFKit
import UIKit

final class DocumentThumbnailProvider {
    static let shared = DocumentThumbnailProvider()

    private let cache = NSCache<NSString, UIImage>()

    func cachedThumbnail(for id: UUID) -> UIImage? {
        cache.object(forKey: id.uuidString as NSString)
    }

    /// Returns the PDF's first-page thumbnail, rendering and caching it on a miss.
    func thumbnail(for id: UUID, fileURL: URL, size: CGSize) async -> UIImage? {
        if let cached = cachedThumbnail(for: id) { return cached }
        let scale = UITraitCollection.current.displayScale
        let pixelSize = CGSize(width: size.width * scale, height: size.height * scale)
        // Rendered off the main thread because opening a large PDF can take noticeable time.
        let image = await Task.detached(priority: .utility) {
            PDFDocument(url: fileURL)?.page(at: 0)?.thumbnail(of: pixelSize, for: .mediaBox)
        }.value
        if let image {
            cache.setObject(image, forKey: id.uuidString as NSString)
        }
        return image
    }

    func removeThumbnail(for id: UUID) {
        cache.removeObject(forKey: id.uuidString as NSString)
    }
}
