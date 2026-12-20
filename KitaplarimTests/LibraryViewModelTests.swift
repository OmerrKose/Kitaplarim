//
//  LibraryViewModelTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 06.11.2026.
//

import XCTest
@testable import Kitaplarim

final class LibraryViewModelTests: XCTestCase {

    @MainActor
    func test_sortOptions_haveIconsAndTitles() {
        for option in LibraryViewModel.SortOption.allCases {
            XCTAssertFalse(option.title.isEmpty, "Option \(option) must have a non-empty title")
            XCTAssertFalse(option.icon.isEmpty, "Option \(option) must have a non-empty icon")
        }

        XCTAssertEqual(LibraryViewModel.SortOption.dateAdded.icon, "calendar.badge.plus")
        XCTAssertEqual(LibraryViewModel.SortOption.name.icon, "textformat")
        XCTAssertEqual(LibraryViewModel.SortOption.author.icon, "person")
        XCTAssertEqual(LibraryViewModel.SortOption.rating.icon, "star")
        XCTAssertEqual(LibraryViewModel.SortOption.status.icon, "bookmark")
        XCTAssertEqual(LibraryViewModel.SortOption.lastRead.icon, "clock")
        XCTAssertEqual(LibraryViewModel.SortOption.series.icon, "books.vertical")
    }

    @MainActor
    func test_groupingModes_haveIcons() {
        for mode in LibraryViewModel.GroupingMode.allCases {
            XCTAssertFalse(mode.icon.isEmpty, "Grouping mode \(mode) must have a non-empty icon")
        }
        XCTAssertEqual(LibraryViewModel.GroupingMode.all.icon, "books.vertical.fill")
        XCTAssertEqual(LibraryViewModel.GroupingMode.byAuthor.icon, "person.2.fill")
    }

    @MainActor
    func test_filteredBooks_sortByAuthor() {
        let vm = LibraryViewModel()
        vm.sortOption = .author

        let bookA = Book(title: "Book 1", authors: ["Ahmet Hamdi Tanpınar"])
        let bookZ = Book(title: "Book 2", authors: ["Zülfü Livaneli"])
        let bookC = Book(title: "Book 3", authors: ["Cemil Meriç"])

        let sorted = vm.filteredBooks([bookZ, bookA, bookC])
        XCTAssertEqual(sorted.map { $0.authors.first ?? "" }, [
            "Ahmet Hamdi Tanpınar",
            "Cemil Meriç",
            "Zülfü Livaneli"
        ])
    }

    @MainActor
    func test_filteredBooks_sortByLastRead() {
        let vm = LibraryViewModel()
        vm.sortOption = .lastRead

        let now = Date()
        let bookOlder = Book(title: "Older Read", authors: ["Author A"])
        bookOlder.lastReadDate = now.addingTimeInterval(-3600)

        let bookNewer = Book(title: "Newer Read", authors: ["Author B"])
        bookNewer.lastReadDate = now

        let bookNeverRead = Book(title: "Never Read", authors: ["Author C"])
        bookNeverRead.lastReadDate = nil

        let sorted = vm.filteredBooks([bookOlder, bookNeverRead, bookNewer])
        XCTAssertEqual(sorted.map(\.title), [
            "Newer Read",
            "Older Read",
            "Never Read"
        ])
    }

    @MainActor
    func test_isFiltered_logic() {
        let vm = LibraryViewModel()
        XCTAssertFalse(vm.isFiltered)

        vm.selectedStatus = .reading
        XCTAssertTrue(vm.isFiltered)

        vm.selectedStatus = nil
        XCTAssertFalse(vm.isFiltered)

        vm.showOnlyLoaned = true
        XCTAssertTrue(vm.isFiltered)

        vm.showOnlyLoaned = false
        XCTAssertFalse(vm.isFiltered)

        vm.sortOption = .name
        XCTAssertTrue(vm.isFiltered)

        vm.sortOption = .dateAdded
        XCTAssertFalse(vm.isFiltered)
    }

    @MainActor
    func test_groups_byAuthor_trimsNamesAndFallsBackForMissingAuthor() {
        let tanpinar = Book(title: "Saatleri Ayarlama Enstitüsü", authors: ["  Ahmet Hamdi Tanpınar "])
        let anonymous = Book(title: "Dede Korkut", authors: [])

        let groups = LibraryViewModel.groups(for: .byAuthor, in: [anonymous, tanpinar])

        XCTAssertEqual(groups.map(\.title), ["Ahmet Hamdi Tanpınar", "Belirtilmemiş Yazar"])
        XCTAssertEqual(groups.map { $0.books.map(\.title) }, [["Saatleri Ayarlama Enstitüsü"], ["Dede Korkut"]])
    }

    @MainActor
    func test_groups_bySeries_putsBooksWithoutSeriesLast() {
        let standalone = Book(title: "Kürk Mantolu Madonna", authors: ["Sabahattin Ali"])
        let second = Book(title: "İnce Memed 2", authors: ["Yaşar Kemal"], series: "İnce Memed", seriesNumber: "2")
        let first = Book(title: "İnce Memed 1", authors: ["Yaşar Kemal"], series: " İnce Memed ", seriesNumber: "1")

        let groups = LibraryViewModel.groups(for: .bySeries, in: [standalone, second, first])

        XCTAssertEqual(groups.map(\.title), ["İnce Memed", "Serisiz"])
        XCTAssertEqual(groups.first?.books.map(\.title), ["İnce Memed 1", "İnce Memed 2"])
        XCTAssertTrue(LibraryViewModel.groups(for: .all, in: [standalone]).isEmpty)
    }

    @MainActor
    func test_dashboardSectionOrder_roundTripsAndFallsBackToDefault() throws {
        XCTAssertEqual(HomeDashboardSection.order(fromJSON: ""), HomeDashboardSection.allCases)
        XCTAssertEqual(HomeDashboardSection.order(fromJSON: "[]"), HomeDashboardSection.allCases)

        let custom: [HomeDashboardSection] = [.featuredQuote, .currentlyReading]
        let json = try XCTUnwrap(HomeDashboardSection.json(for: custom))
        XCTAssertEqual(HomeDashboardSection.order(fromJSON: json), custom)

        // Unknown legacy values (e.g. removed "bookShelf") are skipped without resetting the rest
        XCTAssertEqual(
            HomeDashboardSection.order(fromJSON: #"["bookShelf","readingGoals"]"#),
            [.readingGoals]
        )
        // Malformed JSON falls back to allCases
        XCTAssertEqual(HomeDashboardSection.order(fromJSON: "not-json"), HomeDashboardSection.allCases)
    }
}
