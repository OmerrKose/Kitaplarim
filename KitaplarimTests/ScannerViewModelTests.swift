//
//  ScannerViewModelTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 22.11.2026.
//

import XCTest
@testable import Kitaplarim

@MainActor
final class ScannerViewModelTests: XCTestCase {

    func test_scanningSameBookInOtherISBNFormat_isIgnored() async {
        let item = BookItem(id: "b1", title: "Kitap", authors: [], isbn13: "978-0-306-40615-7")
        let viewModel = ScannerViewModel(searchService: StubSearchService(item: item))

        viewModel.addScannedISBN("0306406152")
        await waitForLookups(viewModel)
        viewModel.addScannedISBN("9780306406157")
        await waitForLookups(viewModel)

        XCTAssertEqual(viewModel.scannedCount, 1)
    }

    func test_removeBook_allowsRescanWhenLookupISBNDiffersFromScannedISBN() async {
        let item = BookItem(id: "b1", title: "Kitap", authors: [], isbn13: "978-0-306-40615-7")
        let viewModel = ScannerViewModel(searchService: StubSearchService(item: item))

        viewModel.addScannedISBN("0306406152")
        await waitForLookups(viewModel)
        XCTAssertEqual(viewModel.scannedCount, 1)

        viewModel.removeBook(at: IndexSet(integer: 0))
        XCTAssertEqual(viewModel.scannedCount, 0)

        viewModel.addScannedISBN("0306406152")
        await waitForLookups(viewModel)
        XCTAssertEqual(viewModel.scannedCount, 1)
    }

    private func waitForLookups(_ viewModel: ScannerViewModel) async {
        for _ in 0..<200 where viewModel.pendingLookupsCount > 0 {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }
}

private final class StubSearchService: BookSearchServiceProtocol {
    let item: BookItem

    init(item: BookItem) {
        self.item = item
    }

    func search(query: String, limit: Int, offset: Int) async throws -> [BookItem] { [] }
    func lookupISBN(_ isbn: String) async throws -> BookItem? { item }
    func resetCircuits() async {}
}
