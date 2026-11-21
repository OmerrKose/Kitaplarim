//
//  DocumentThumbnailProvider.swift
//  Kitaplarim
//

import PDFKit
import UIKit

/// Renders and caches first-page thumbnails of PDF documents. Rendering happens off the main
/// thread because opening a large PDF can take noticeable time.
final class DocumentThumbnailProvider {
    static let shared = DocumentThumbnailProvider()

    private let cache = NSCache<NSString, UIImage>()

    func cachedThumbnail(for id: UUID) -> UIImage? {
        cache.object(forKey: id.uuidString as NSString)
    }

    func thumbnail(for id: UUID, fileURL: URL, size: CGSize) async -> UIImage? {
        if let cached = cachedThumbnail(for: id) { return cached }
        let scale = UITraitCollection.current.displayScale
        let pixelSize = CGSize(width: size.width * scale, height: size.height * scale)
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
