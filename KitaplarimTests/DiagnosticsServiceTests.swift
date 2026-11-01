//
//  DiagnosticsServiceTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 02.11.2026.
//

import XCTest
@testable import Kitaplarim

final class DiagnosticsServiceTests: XCTestCase {

    override func setUp() {
        super.setUp()
        DiagnosticsService.shared.clearAllReports()
    }

    override func tearDown() {
        DiagnosticsService.shared.clearAllReports()
        super.tearDown()
    }

    func testRecordAndLoadReport() {
        let expectation = expectation(description: "Report saved")
        let service = DiagnosticsService.shared

        service.recordReport(
            type: "Çökme (Crash)",
            summary: "Signal: 11 (SIGSEGV)",
            details: ["signal": "11", "terminationReason": "Namespace SIGNAL, Code 11"]
        )

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            let reports = service.loadReports()
            XCTAssertFalse(reports.isEmpty, "Should load at least one report")
            if let report = reports.first {
                XCTAssertEqual(report.type, "Çökme (Crash)")
                XCTAssertEqual(report.summary, "Signal: 11 (SIGSEGV)")
                XCTAssertEqual(report.details["signal"], "11")
                XCTAssertFalse(report.appVersion.isEmpty)
                XCTAssertFalse(report.osVersion.isEmpty)
                XCTAssertNotNil(service.fileURL(for: report.id))
            }
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2.0)
    }

    func testPruneKeepsMax20Reports() {
        let expectation = expectation(description: "Pruning complete")
        let service = DiagnosticsService.shared

        // Record 25 reports with slightly incremented timestamps
        for i in 1...25 {
            service.recordReport(
                type: "Hang",
                summary: "Takılma \(i)",
                details: ["index": "\(i)"],
                date: Date(timeIntervalSince1970: TimeInterval(1_000_000 + i * 10))
            )
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            let reports = service.loadReports()
            XCTAssertEqual(reports.count, 20, "Should keep only the last 20 reports")
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2.0)
    }

    func testDeleteSingleReport() {
        let expectation = expectation(description: "Report deleted")
        let service = DiagnosticsService.shared

        service.recordReport(
            type: "CPU Aşımı",
            summary: "CPU testi",
            details: [:]
        )

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            let initialReports = service.loadReports()
            guard let first = initialReports.first else {
                XCTFail("No report found to delete")
                expectation.fulfill()
                return
            }

            service.deleteReport(id: first.id)
            let remaining = service.loadReports()
            XCTAssertFalse(remaining.contains(where: { $0.id == first.id }))
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2.0)
    }

    func testClearAllReports() {
        let expectation = expectation(description: "All reports cleared")
        let service = DiagnosticsService.shared

        service.recordReport(type: "Test1", summary: "Özet 1")
        service.recordReport(type: "Test2", summary: "Özet 2")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertFalse(service.loadReports().isEmpty)
            service.clearAllReports()
            XCTAssertTrue(service.loadReports().isEmpty)
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2.0)
    }

    func testReportShareableText() {
        let report = DiagnosticReport(
            id: "TEST-ID-1234",
            timestamp: Date(timeIntervalSince1970: 1700000000),
            type: "Takılma (Hang)",
            summary: "UI donması 2 sn",
            details: ["duration": "2.00s"],
            appVersion: "1.0 (1)",
            osVersion: "iOS 18.0"
        )

        let shareText = report.shareableText
        XCTAssertTrue(shareText.contains("Takılma (Hang)"))
        XCTAssertTrue(shareText.contains("UI donması 2 sn"))
        XCTAssertTrue(shareText.contains("1.0 (1)"))
        XCTAssertTrue(shareText.contains("iOS 18.0"))
        XCTAssertTrue(shareText.contains("duration: 2.00s"))
    }
}
