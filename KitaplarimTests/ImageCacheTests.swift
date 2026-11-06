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

    func test_memoryCache_insertionAndRetrieval() async {
        // Given
        let url = URL(string: "https://example.com/image.jpg")!
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20))
        let image = renderer.image { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
        }
        // When
        await sut.insert(image, for: url)

        // Then
        let cachedImage = await sut.image(for: url)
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
        await sut.insert(image, for: url)

        // Wait for async disk write
        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds

        // Then
        let diskImage = await sut.loadFromDisk(for: url)
        XCTAssertNotNil(diskImage)
    }

    func test_removeImage_removesFromMemoryAndDisk() async {
        // Given
        let url = URL(string: "https://example.com/remove-me.jpg")!
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20))
        let image = renderer.image { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
        }
        await sut.insert(image, for: url)
        try? await Task.sleep(nanoseconds: 200_000_000)

        // When
        await sut.removeImage(for: url)
        try? await Task.sleep(nanoseconds: 200_000_000)

        // Then
        let memImage = await sut.image(for: url)
        XCTAssertNil(memImage)
        let diskImage = await sut.loadFromDisk(for: url)
        XCTAssertNil(diskImage)
    }

    func test_clearCache_removesAllContent() async {
        // Given
        let url1 = URL(string: "https://example.com/1.jpg")!
        let url2 = URL(string: "https://example.com/2.jpg")!
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20))
        let image = renderer.image { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
        }
        await sut.insert(image, for: url1)
        await sut.insert(image, for: url2)
        try? await Task.sleep(nanoseconds: 500_000_000)

        // When
        await sut.clearCache()
        try? await Task.sleep(nanoseconds: 500_000_000)

        // Then
        let mem1 = await sut.image(for: url1)
        let mem2 = await sut.image(for: url2)
        let disk1 = await sut.loadFromDisk(for: url1)
        let disk2 = await sut.loadFromDisk(for: url2)
        XCTAssertNil(mem1)
        XCTAssertNil(mem2)
        XCTAssertNil(disk1)
        XCTAssertNil(disk2)
    }

    func test_sha256_differentStringsProduceDifferentHashes() async {
        // Given
        let url1 = URL(string: "https://example.com/a.jpg")!
        let url2 = URL(string: "https://example.com/b.jpg")!
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10))
        let image = renderer.image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 10, height: 10))
        }

        // When
        await sut.insert(image, for: url1)
        await sut.insert(image, for: url2)

        // Wait for async disk write
        try? await Task.sleep(nanoseconds: 500_000_000)

        // Then - verify two distinct files exist in the cache directory
        let files = try? FileManager.default.contentsOfDirectory(at: tempDirectory, includingPropertiesForKeys: nil)
        XCTAssertEqual(files?.count, 2, "Each unique URL should produce a unique hash and file")
    }

    func test_isBlankPlaceholder_oneByOneImage() {
        let renderer1x1 = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1))
        let blank1x1 = renderer1x1.image { _ in }
        XCTAssertTrue(blank1x1.isBlankPlaceholder, "1x1 image must be detected as blank placeholder")
        XCTAssertFalse(blank1x1.isValidCoverImage, "1x1 image must not be considered a valid cover image")

        let renderer2x2 = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2))
        let blank2x2 = renderer2x2.image { _ in }
        XCTAssertTrue(blank2x2.isBlankPlaceholder, "2x2 image must be detected as blank placeholder")
        XCTAssertFalse(blank2x2.isValidCoverImage)

        let renderer8x8 = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8))
        let blank8x8 = renderer8x8.image { _ in }
        XCTAssertTrue(blank8x8.isBlankPlaceholder, "Image with dimension < 10 must be detected as blank placeholder")
        XCTAssertFalse(blank8x8.isValidCoverImage)

        let rendererValid = UIGraphicsImageRenderer(size: CGSize(width: 60, height: 90))
        let valid = rendererValid.image { ctx in
            UIColor.green.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 60, height: 90))
        }
        XCTAssertFalse(valid.isBlankPlaceholder, "Normal sized image must not be detected as blank placeholder")
        XCTAssertTrue(valid.isValidCoverImage)
    }

    func test_imageCache_rejectsOneByOneBlankImageInsertion() async {
        let url = URL(string: "https://example.com/blank-cover.jpg")!
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1))
        let blankImage = renderer.image { _ in }

        await sut.insert(blankImage, for: url)

        let cachedMemory = await sut.image(for: url)
        XCTAssertNil(cachedMemory, "ImageCache must not cache 1x1 blank image in memory")

        let cachedDisk = await sut.loadFromDisk(for: url)
        XCTAssertNil(cachedDisk, "ImageCache must not cache 1x1 blank image on disk")
    }
}
