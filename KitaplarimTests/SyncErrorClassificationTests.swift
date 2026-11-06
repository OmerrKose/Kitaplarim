//
//  SyncErrorClassificationTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 06.11.2026.
//

import XCTest
@testable import Kitaplarim

final class SyncErrorClassificationTests: XCTestCase {

    func testTransportErrorClassification() {
        let transportCodes: [URLError.Code] = [
            .cannotConnectToHost,
            .cannotFindHost,
            .timedOut,
            .networkConnectionLost,
            .notConnectedToInternet,
            .dnsLookupFailed,
            .secureConnectionFailed
        ]

        for code in transportCodes {
            let urlError = URLError(code)
            XCTAssertTrue(
                SyncErrorClassifier.isTransportError(urlError),
                "Code \(code) must be identified as a transport error"
            )

            let category = SyncErrorClassifier.classify(urlError)
            XCTAssertEqual(
                category,
                .transport(code),
                "Code \(code) should classify as .transport(\(code))"
            )

            let userMessage = SyncErrorClassifier.userFacingErrorMessage(for: category)
            XCTAssertTrue(
                userMessage.hasPrefix("Eşitleme başarısız:"),
                "User message should have standard Turkish prefix"
            )

            let syncClientError = SyncClientError.transport(code, "Connection dropped")
            XCTAssertTrue(
                SyncErrorClassifier.isTransportError(syncClientError),
                "SyncClientError.transport must be identified as transport"
            )
            XCTAssertEqual(
                SyncErrorClassifier.classify(syncClientError),
                .transport(code)
            )
        }
    }

    func testNonTransportURLErrorsNotClassifiedAsTransport() {
        let nonTransportCodes: [URLError.Code] = [
            .badURL,
            .cancelled,
            .unsupportedURL,
            .userCancelledAuthentication
        ]

        for code in nonTransportCodes {
            let urlError = URLError(code)
            XCTAssertFalse(
                SyncErrorClassifier.isTransportError(urlError),
                "Code \(code) must NOT be classified as transport error"
            )

            let category = SyncErrorClassifier.classify(urlError)
            if case .transport = category {
                XCTFail("Non-transport code \(code) should not produce .transport category")
            }
        }
    }

    func testHttpErrorClassification() {
        let http400 = SyncClientError.http(statusCode: 400, bodySnippet: "{\"error\":\"DeviceId is required\"}")
        XCTAssertFalse(SyncErrorClassifier.isTransportError(http400))
        let cat400 = SyncErrorClassifier.classify(http400)
        XCTAssertEqual(cat400, .http(statusCode: 400, bodySnippet: "{\"error\":\"DeviceId is required\"}"))
        XCTAssertEqual(
            SyncErrorClassifier.userFacingErrorMessage(for: cat400),
            "Eşitleme başarısız: Geçersiz veri isteği (HTTP 400)"
        )

        let http500 = SyncClientError.http(statusCode: 500, bodySnippet: "Database failure")
        XCTAssertFalse(SyncErrorClassifier.isTransportError(http500))
        let cat500 = SyncErrorClassifier.classify(http500)
        XCTAssertEqual(cat500, .http(statusCode: 500, bodySnippet: "Database failure"))
        XCTAssertEqual(
            SyncErrorClassifier.userFacingErrorMessage(for: cat500),
            "Eşitleme başarısız: Sunucu hatası (HTTP 500)"
        )

        let appHttp = AppError.httpError(404)
        XCTAssertFalse(SyncErrorClassifier.isTransportError(appHttp))
        let cat404 = SyncErrorClassifier.classify(appHttp)
        XCTAssertEqual(cat404, .http(statusCode: 404, bodySnippet: ""))
        XCTAssertEqual(
            SyncErrorClassifier.userFacingErrorMessage(for: cat404),
            "Eşitleme başarısız: Eşitleme servisi bulunamadı (HTTP 404)"
        )
    }

    func testDecodingErrorClassification() {
        struct Dummy: Decodable {
            let id: Int
            let name: String
        }

        let badJson = """
        { "id": "not-an-int", "name": "Test" }
        """.data(using: .utf8)!

        do {
            _ = try JSONDecoder().decode(Dummy.self, from: badJson)
            XCTFail("Expected decoding failure")
        } catch let decErr as DecodingError {
            XCTAssertFalse(SyncErrorClassifier.isTransportError(decErr))
            let category = SyncErrorClassifier.classify(decErr)
            guard case .decoding(let details, let codingPath) = category else {
                XCTFail("Expected decoding category, got \(category)")
                return
            }
            XCTAssertFalse(details.isEmpty)
            XCTAssertEqual(codingPath, "id")
            XCTAssertEqual(
                SyncErrorClassifier.userFacingErrorMessage(for: category),
                "Eşitleme başarısız: Sunucu veri biçimi uyumsuz"
            )
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func testOtherErrorClassification() {
        let customError = NSError(domain: "com.omerkose.kitaplarim.test", code: 42, userInfo: [
            NSLocalizedDescriptionKey: "Veritabanı kilitlendi"
        ])
        XCTAssertFalse(SyncErrorClassifier.isTransportError(customError))
        let category = SyncErrorClassifier.classify(customError)
        XCTAssertEqual(category, .other("Veritabanı kilitlendi"))
        XCTAssertEqual(
            SyncErrorClassifier.userFacingErrorMessage(for: category),
            "Eşitleme başarısız: Veritabanı kilitlendi"
        )
    }
}
