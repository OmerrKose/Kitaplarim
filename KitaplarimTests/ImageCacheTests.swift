//
//  ImageCacheTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 15.02.2026.
//

import XCTest
import UIKit
@testable import Kitaplarim

final class ImageCacheTests: XCTestCase {
    var sut: ImageCache!
    var tempDirectory: URL!

    override func setUp() {
        super.setUp()
        tempDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(UUID().uuidString)
        sut = ImageCache(cacheDirectory: tempDirectory)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDirectory)
        sut = nil
        super.tearDown()
    }

    func test_memoryCache_insertionAndRetrieval() {
        // Given
        let url = URL(string: "https://example.com/image.jpg")!
        let image = UIImage() // In a real test, use a real image if possible, but UIImage() is enough for object equality check in NSCache

        // When
        sut.insert(image, for: url)

        // Then
        let cachedImage = sut.image(for: url)
        XCTAssertNotNil(cachedImage)
    }

    func test_diskCache_insertionAndRetrieval() async {
        // Given
        let url = URL(string: "https://example.com/disk-image.jpg")!
        // Create a small red image
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10))
        let image = renderer.image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 10, height: 10))
        }

        // When
        sut.insert(image, for: url)

        // Wait for async disk write
        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds

        // Then
        let diskImage = await sut.loadFromDisk(for: url)
        XCTAssertNotNil(diskImage)
    }

    func test_removeImage_removesFromMemoryAndDisk() async {
        // Given
        let url = URL(string: "https://example.com/remove-me.jpg")!
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1))
        let image = renderer.image { _ in }

        sut.insert(image, for: url)
        try? await Task.sleep(nanoseconds: 200_000_000)

        // When
        sut.removeImage(for: url)
        try? await Task.sleep(nanoseconds: 200_000_000)

        // Then
        XCTAssertNil(sut.image(for: url))
        let diskImage = await sut.loadFromDisk(for: url)
        XCTAssertNil(diskImage)
    }

    func test_clearCache_removesAllContent() async {
        // Given
        let url1 = URL(string: "https://example.com/1.jpg")!
        let url2 = URL(string: "https://example.com/2.jpg")!
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1))
        let image = renderer.image { _ in }

        sut.insert(image, for: url1)
        sut.insert(image, for: url2)
        try? await Task.sleep(nanoseconds: 500_000_000)

        // When
        sut.clearCache()
        try? await Task.sleep(nanoseconds: 500_000_000)

        // Then
        XCTAssertNil(sut.image(for: url1))
        XCTAssertNil(sut.image(for: url2))
        XCTAssertNil(await sut.loadFromDisk(for: url1))
        XCTAssertNil(await sut.loadFromDisk(for: url2))
    }

    func test_sha256_differentStringsProduceDifferentHashes() async {
        // Given
        let url1 = URL(string: "https://example.com/a.jpg")!
        let url2 = URL(string: "https://example.com/b.jpg")!
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1))
        let image = renderer.image { _ in }

        // When
        sut.insert(image, for: url1)
        sut.insert(image, for: url2)

        // Wait for async disk write
        try? await Task.sleep(nanoseconds: 500_000_000)

        // Then - verify two distinct files exist in the cache directory
        let files = try? FileManager.default.contentsOfDirectory(at: tempDirectory, includingPropertiesForKeys: nil)
        XCTAssertEqual(files?.count, 2, "Each unique URL should produce a unique hash and file")
    }
}
