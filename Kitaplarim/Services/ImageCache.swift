//
//  ImageCache.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import Foundation
import UIKit
import CryptoKit

class ImageCache {
    static let shared = ImageCache()

    private let cache = NSCache<NSString, UIImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let ioQueue = DispatchQueue(label: "com.kitaplarim.ImageCache.io", qos: .background)

    internal init(cacheDirectory: URL? = nil) {
        // Set limits for memory cache
        cache.countLimit = 100 // Keep up to 100 images
        cache.totalCostLimit = 1024 * 1024 * 50 // 50 MB

        // Setup disk cache directory
        if let cacheDirectory = cacheDirectory {
            self.cacheDirectory = cacheDirectory
        } else if let cachesDir = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first {
            self.cacheDirectory = cachesDir.appendingPathComponent("ImageCache")
        } else {
            self.cacheDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
        }

        try? fileManager.createDirectory(at: self.cacheDirectory, withIntermediateDirectories: true)
    }

    // Memory Cache (Synchronous, fast)
    func image(for url: URL) -> UIImage? {
        let key = url.absoluteString as NSString
        return cache.object(forKey: key)
    }

    // Disk Cache (Asynchronous, slow)
    func loadFromDisk(for url: URL) async -> UIImage? {
        let key = url.absoluteString
        let filename = sha256(key)
        let fileURL = cacheDirectory.appendingPathComponent(filename)

        return await Task.detached(priority: .background) {
            if let data = try? Data(contentsOf: fileURL), let image = UIImage(data: data) {
                return image
            }
            return nil
        }.value
    }

    func insert(_ image: UIImage, for url: URL) {
        let key = url.absoluteString as NSString

        // Save to memory cache (Thread-safe)
        cache.setObject(image, forKey: key)

        // Save to disk cache (async)
        let filename = sha256(url.absoluteString)
        let fileURL = cacheDirectory.appendingPathComponent(filename)

        ioQueue.async { [weak self] in
            guard self != nil else { return }
            // Check if file exists before writing? No, just overwrite or write if needed.
            // Converting to data is expensive, do it on background queue.
            if let data = image.jpegData(compressionQuality: 0.8) {
                try? data.write(to: fileURL)
            }
        }
    }

    func removeImage(for url: URL) {
        let key = url.absoluteString as NSString
        cache.removeObject(forKey: key)

        let filename = sha256(url.absoluteString)
        let fileURL = cacheDirectory.appendingPathComponent(filename)

        ioQueue.async {
            try? FileManager.default.removeItem(at: fileURL)
        }
    }

    func clearCache() {
        cache.removeAllObjects()
        ioQueue.async { [weak self] in
            guard let self = self else { return }
            try? self.fileManager.removeItem(at: self.cacheDirectory)
            try? self.fileManager.createDirectory(at: self.cacheDirectory, withIntermediateDirectories: true)
        }
    }

    private func sha256(_ string: String) -> String {
        let inputData = Data(string.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }
}
