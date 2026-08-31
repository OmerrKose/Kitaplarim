//
//  ImageCache.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 17.02.2026.
//

import Foundation
import UIKit
import CryptoKit

actor ImageCache {
    static let shared = ImageCache()
    
    private let memoryCache = NSCache<NSString, UIImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    
    init(cacheDirectory: URL? = nil) {
        memoryCache.countLimit = 100
        memoryCache.totalCostLimit = 1024 * 1024 * 50 // 50 MB
        
        if let dir = cacheDirectory {
            self.cacheDirectory = dir
        } else if let cachesDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first {
            self.cacheDirectory = cachesDir.appendingPathComponent("ImageCache")
        } else {
            self.cacheDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
        }
        try? FileManager.default.createDirectory(at: self.cacheDirectory, withIntermediateDirectories: true)
    }
    
    // MARK: - Memory Cache
    
    func image(for url: URL) -> UIImage? {
        memoryCache.object(forKey: url.absoluteString as NSString)
    }
    
    // MARK: - Disk Cache
    
    func loadFromDisk(for url: URL) async -> UIImage? {
        let fileURL = diskURL(for: url)
        return await Task.detached(priority: .background) {
            guard let data = try? Data(contentsOf: fileURL) else { return nil }
            return UIImage(data: data)
        }.value
    }
    
    func insert(_ image: UIImage, for url: URL) {
        memoryCache.setObject(image, forKey: url.absoluteString as NSString)
        let fileURL = diskURL(for: url)
        Task.detached(priority: .background) {
            if let data = image.jpegData(compressionQuality: 0.8) {
                try? data.write(to: fileURL)
            }
        }
    }
    
    func removeImage(for url: URL) {
        memoryCache.removeObject(forKey: url.absoluteString as NSString)
        let fileURL = diskURL(for: url)
        Task.detached(priority: .background) {
            try? FileManager.default.removeItem(at: fileURL)
        }
    }
    
    /// Removes disk cache entries older than the given number of days.
    func clearOldEntries(olderThanDays days: Int = 30) {
        let cutoff = Date().addingTimeInterval(-Double(days) * 86400)
        Task.detached(priority: .background) { [cacheDirectory = self.cacheDirectory] in
            guard let files = try? FileManager.default.contentsOfDirectory(
                at: cacheDirectory, includingPropertiesForKeys: [.contentModificationDateKey]
            ) else { return }
            for file in files {
                let attrs = try? file.resourceValues(forKeys: [.contentModificationDateKey])
                if let modified = attrs?.contentModificationDate, modified < cutoff {
                    try? FileManager.default.removeItem(at: file)
                }
            }
        }
    }
    
    // MARK: - Private
    
    private func diskURL(for url: URL) -> URL {
        cacheDirectory.appendingPathComponent(sha256(url.absoluteString))
    }
    
    private func sha256(_ string: String) -> String {
        let data = Data(string.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}
