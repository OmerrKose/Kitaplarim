//
//  LibraryViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import SwiftUI
import Observation

@Observable
final class LibraryViewModel {
    // Filter & Sort State
    var selectedStatus: ReadingStatus? = nil
    var selectedGenre: String? = nil
    var searchText: String = ""
    var sortOption: SortOption = .dateAdded

    enum DisplayMode: String, CaseIterable, Identifiable {
        case list = "Detaylı Liste"
        case grid = "Geniş Kartlar"
        case covers = "Kitaplık Rafı"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .list: return "list.bullet"
            case .grid: return "square.grid.2x2"
            case .covers: return "books.vertical.fill"
            }
        }
    }

    var displayMode: DisplayMode = .grid {
        didSet {
            UserDefaults.standard.set(displayMode.rawValue, forKey: "libraryDisplayMode")
            isGridMode = (displayMode != .list)
        }
    }

    var isGridMode: Bool = true
    
    // Sheet state
    var showScannerSheet = false
    var showScannedList = false
    var showManualEntry = false
    var showCameraDeniedAlert = false
    
    // Grouping State
    var groupingMode: GroupingMode = .all

    enum GroupingMode: String, CaseIterable, Identifiable {
        case all = "Tüm Kitaplar"
        case byAuthor = "Yazarlar"
        case byPublisher = "Yayınevleri"
        case byCategory = "Kategoriler"

        var id: String { rawValue }
    }
    
    enum SortOption: String, CaseIterable {
        case dateAdded = "Date Added"
        case name      = "Name"
        case rating    = "Rating"
        case manual    = "Manuel Sıra"
    }
    
    init() {
        if let saved = UserDefaults.standard.string(forKey: "libraryDisplayMode"),
           let mode = DisplayMode(rawValue: saved) {
            self.displayMode = mode
            self.isGridMode = (mode != .list)
        } else {
            let legacyGrid = UserDefaults.standard.bool(forKey: "libraryViewMode")
            let mode: DisplayMode = legacyGrid ? .grid : .list
            self.displayMode = mode
            self.isGridMode = (mode != .list)
        }
    }
    
    var isFiltered: Bool {
        selectedStatus != nil || selectedGenre != nil || sortOption != .dateAdded
    }
    
    func filteredBooks(_ books: [Book]) -> [Book] {
        let filtered = books.filter { book in
            let statusMatch = selectedStatus == nil || book.status == selectedStatus
            let genreMatch = selectedGenre == nil || book.genre == selectedGenre
            let searchMatch = book.matches(query: searchText)
            return statusMatch && genreMatch && searchMatch
        }
        switch sortOption {
        case .dateAdded: return filtered
        case .name:      return filtered.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .rating:    return filtered.sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
        case .manual:    return filtered.sorted { ($0.manualSortOrder ?? Int.max) < ($1.manualSortOrder ?? Int.max) }
        }
    }
    
    func availableGenres(from books: [Book]) -> [String] {
        Array(Set(books.compactMap(\.genre).filter { !$0.isEmpty })).sorted()
    }
    
    func toggleGridMode() {
        withAnimation(.easeInOut(duration: 0.25)) {
            switch displayMode {
            case .list: displayMode = .grid
            case .grid: displayMode = .covers
            case .covers: displayMode = .list
            }
        }
    }
    
    func moveBooks(_ books: [Book], from source: IndexSet, to destination: Int) {
        var ordered = books
        ordered.move(fromOffsets: source, toOffset: destination)
        for (i, book) in ordered.enumerated() { book.manualSortOrder = i }
        sortOption = .manual
    }
    
    func swapSortOrder(source: Book, target: Book, in books: [Book]) {
        for (i, b) in books.enumerated() {
            if b.manualSortOrder == nil { b.manualSortOrder = i }
        }
        let tmp = source.manualSortOrder ?? 0
        source.manualSortOrder = target.manualSortOrder ?? 0
        target.manualSortOrder = tmp
        sortOption = .manual
    }

    // MARK: - Grouping Helpers

    func groupedByAuthor(_ books: [Book]) -> [(title: String, books: [Book])] {
        let filtered = filteredBooks(books)
        var groups = [String: [Book]]()

        for book in filtered {
            let authorList = book.authors.isEmpty ? ["Belirtilmemiş Yazar"] : book.authors
            for author in authorList {
                let trimmed = author.trimmingCharacters(in: .whitespaces)
                let name = trimmed.isEmpty ? "Belirtilmemiş Yazar" : trimmed
                groups[name, default: []].append(book)
            }
        }

        return groups.map { (title: $0.key, books: $0.value) }
            .sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    func groupedByPublisher(_ books: [Book]) -> [(title: String, books: [Book])] {
        let filtered = filteredBooks(books)
        var groups = [String: [Book]]()

        for book in filtered {
            let pub = book.publisher?.trimmingCharacters(in: .whitespaces)
            let name = (pub == nil || pub!.isEmpty) ? "Belirtilmemiş Yayınevi" : pub!
            groups[name, default: []].append(book)
        }

        return groups.map { (title: $0.key, books: $0.value) }
            .sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    func groupedByCategory(_ books: [Book]) -> [(title: String, books: [Book])] {
        let filtered = filteredBooks(books)
        var groups = [String: [Book]]()

        for book in filtered {
            let cat = book.genre ?? book.categories?.first
            let name = (cat == nil || cat!.trimmingCharacters(in: .whitespaces).isEmpty) ? "Kategorisiz" : cat!.trimmingCharacters(in: .whitespaces)
            groups[name, default: []].append(book)
        }

        return groups.map { (title: $0.key, books: $0.value) }
            .sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }
}
