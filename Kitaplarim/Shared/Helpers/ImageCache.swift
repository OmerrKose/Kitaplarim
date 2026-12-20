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
    
    // NSCache is inherently thread-safe across concurrent threads
    private nonisolated(unsafe) let memoryCache = NSCache<NSString, UIImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private var inFlightTasks: [URL: Task<UIImage?, Never>] = [:]
    
    init(cacheDirectory: URL? = nil) {
        memoryCache.countLimit = 150
        memoryCache.totalCostLimit = 1024 * 1024 * 60 // 60 MB
        
        if let dir = cacheDirectory {
            self.cacheDirectory = dir
        } else if let cachesDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first {
            self.cacheDirectory = cachesDir.appendingPathComponent("ImageCache")
        } else {
            self.cacheDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
        }
        try? FileManager.default.createDirectory(at: self.cacheDirectory, withIntermediateDirectories: true)
    }
    
    // MARK: - Synchronous Fast Memory Cache (Zero context-switching / no actor hopping)
    
    nonisolated func memoryCachedImage(for url: URL) -> UIImage? {
        guard let image = memoryCache.object(forKey: url.absoluteString as NSString) else { return nil }
        guard image.isValidCoverImage else {
            memoryCache.removeObject(forKey: url.absoluteString as NSString)
            return nil
        }
        return image
    }
    
    func image(for url: URL) -> UIImage? {
        memoryCachedImage(for: url)
    }
    
    // MARK: - In-Flight Deduplication & Disk Loading
    
    func loadOrDownload(from url: URL) async -> UIImage? {
        // 1. Check memory
        if let memoryImage = memoryCachedImage(for: url) {
            return memoryImage
        }
        
        // 2. Return in-flight task if already downloading
        if let ongoing = inFlightTasks[url] {
            return await ongoing.value
        }
        
        // 3. Start download task
        let task = Task<UIImage?, Never> { [weak self] in
            guard let self else { return nil }
            // Check disk first
            let fileURL = await self.diskURL(for: url)
            if let data = try? Data(contentsOf: fileURL), let diskImage = UIImage(data: data) {
                if diskImage.isValidCoverImage {
                    await self.insert(diskImage, rawData: nil, for: url)
                    return diskImage
                } else {
                    try? FileManager.default.removeItem(at: fileURL)
                }
            }
            
            // Download from network
            do {
                var request = URLRequest(url: url)
                request.timeoutInterval = 15
                let (data, response) = try await URLSession.shared.data(for: request)
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200,
                   let image = UIImage(data: data) {
                    if image.isValidCoverImage {
                        await self.insert(image, rawData: data, for: url)
                        return image
                    } else {
                        AppLog.network.warning("Ignored blank placeholder cover image (\(image.size.width)x\(image.size.height)) from \(url.absoluteString, privacy: .private)")
                        return nil
                    }
                }
            } catch {
                AppLog.network.error("Download failed for \(url.absoluteString, privacy: .private): \(error.localizedDescription, privacy: .public)")
            }
            return nil
        }
        
        inFlightTasks[url] = task
        let result = await task.value
        inFlightTasks.removeValue(forKey: url)
        return result
    }
    
    // MARK: - Disk Cache
    
    func loadFromDisk(for url: URL) -> UIImage? {
        let fileURL = diskURL(for: url)
        guard let data = try? Data(contentsOf: fileURL), let image = UIImage(data: data) else { return nil }
        guard image.isValidCoverImage else {
            try? fileManager.removeItem(at: fileURL)
            return nil
        }
        return image
    }
    
    func insert(_ image: UIImage, rawData: Data? = nil, for url: URL) {
        guard image.isValidCoverImage else { return }
        memoryCache.setObject(image, forKey: url.absoluteString as NSString)
        let fileURL = diskURL(for: url)
        Task.detached(priority: .utility) {
            if let rawData {
                try? rawData.write(to: fileURL)
            } else if let data = image.jpegData(compressionQuality: 0.85) ?? image.pngData() {
                try? data.write(to: fileURL)
            }
        }
    }
    
    func removeImage(for url: URL) {
        memoryCache.removeObject(forKey: url.absoluteString as NSString)
        let fileURL = diskURL(for: url)
        try? fileManager.removeItem(at: fileURL)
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

    /// Clears all memory and disk cache entries.
    func clearCache() {
        memoryCache.removeAllObjects()
        let files = (try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)) ?? []
        for file in files {
            try? fileManager.removeItem(at: file)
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

// MARK: - Placeholder / Blank Cover Detection

extension UIImage {
    /// Detects missing/blank images returned by APIs (e.g. Open Library 1×1 blank pixel or tiny placeholder).
    /// Returns true if pixel size is <= 2×2 or width/height in points is < 10.
    nonisolated public var isBlankPlaceholder: Bool {
        let pixelWidth = size.width * scale
        let pixelHeight = size.height * scale
        if pixelWidth <= 2 && pixelHeight <= 2 {
            return true
        }
        if size.width < 10 || size.height < 10 {
            return true
        }
        return false
    }

    nonisolated public var isValidCoverImage: Bool {
        !isBlankPlaceholder
    }
}
