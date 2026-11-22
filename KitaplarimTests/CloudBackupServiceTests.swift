//
//  CloudBackupServiceTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 06.11.2026.
//

import XCTest
@testable import Kitaplarim

@MainActor
final class CloudBackupServiceTests: XCTestCase {

    override func setUp() async throws {
        try await super.setUp()
        try? CloudBackupService.shared.deleteAllBackups()
    }

    override func tearDown() async throws {
        try? CloudBackupService.shared.deleteAllBackups()
        try await super.tearDown()
    }

    func test_mostRecentBackupDate_whenNoBackups_returnsNil() {
        XCTAssertNil(CloudBackupService.shared.mostRecentBackupDate())
        XCTAssertTrue(CloudBackupService.shared.listLocalBackups().isEmpty)
    }

    func test_mostRecentBackupDate_whenBackupExists_returnsFileDate() throws {
        let folder = CloudBackupService.shared.localBackupFolderURL
        let testFile = folder.appendingPathComponent("Kitaplarim_Yedek_Test.kitaplarim")
        try "test data".write(to: testFile, atomically: true, encoding: .utf8)

        let mostRecent = CloudBackupService.shared.mostRecentBackupDate()
        XCTAssertNotNil(mostRecent)

        let list = CloudBackupService.shared.listLocalBackups()
        XCTAssertEqual(list.count, 1)
        XCTAssertEqual(list.first?.url.lastPathComponent, "Kitaplarim_Yedek_Test.kitaplarim")
        XCTAssertEqual(list.first?.modifiedAt, mostRecent)

        // Clean up
        try CloudBackupService.shared.deleteBackup(at: testFile)
        XCTAssertNil(CloudBackupService.shared.mostRecentBackupDate())
    }

    func test_deleteAllBackups_clearsAllAndResetsMostRecentDate() throws {
        let folder = CloudBackupService.shared.localBackupFolderURL
        let file1 = folder.appendingPathComponent("Kitaplarim_Yedek_1.kitaplarim")
        let file2 = folder.appendingPathComponent("Kitaplarim_Yedek_2.kitaplarim")
        try "data1".write(to: file1, atomically: true, encoding: .utf8)
        try "data2".write(to: file2, atomically: true, encoding: .utf8)

        XCTAssertEqual(CloudBackupService.shared.listLocalBackups().count, 2)
        XCTAssertNotNil(CloudBackupService.shared.mostRecentBackupDate())

        try CloudBackupService.shared.deleteAllBackups()

        XCTAssertTrue(CloudBackupService.shared.listLocalBackups().isEmpty)
        XCTAssertNil(CloudBackupService.shared.mostRecentBackupDate())
    }
}
