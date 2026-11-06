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
    var showOnlyLoaned: Bool = false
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
        }
    }
    
    // Grouping State
    var groupingMode: GroupingMode = .all

    enum GroupingMode: String, CaseIterable, Identifiable {
        case all = "Tüm Kitaplar"
        case byAuthor = "Yazarlar"
        case byPublisher = "Yayınevleri"
        case byCategory = "Kategoriler"
        case bySeries = "Seri"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .all: return "books.vertical.fill"
            case .byAuthor: return "person.2.fill"
            case .byPublisher: return "building.2.fill"
            case .byCategory: return "folder.fill"
            case .bySeries: return "rectangle.stack.fill"
            }
        }
    }
    
    enum SortOption: String, CaseIterable, Identifiable {
        case dateAdded = "dateAdded"
        case name      = "name"
        case author    = "author"
        case rating    = "rating"
        case status    = "status"
        case lastRead  = "lastRead"
        case series    = "series"

        var id: String { rawValue }

        var title: String {
            switch self {
            case .dateAdded: return "Eklenme Tarihi"
            case .name:      return "Başlık"
            case .author:    return "Yazar"
            case .rating:    return "Değerlendirme"
            case .status:    return "Okuma Durumu"
            case .lastRead:  return "Son Okunan"
            case .series:    return "Seri Sırası"
            }
        }

        var icon: String {
            switch self {
            case .dateAdded: return "calendar.badge.plus"
            case .name:      return "textformat"
            case .author:    return "person"
            case .rating:    return "star"
            case .status:    return "bookmark"
            case .lastRead:  return "clock"
            case .series:    return "books.vertical"
            }
        }
    }
    
    init() {
        if let saved = UserDefaults.standard.string(forKey: "libraryDisplayMode"),
           let mode = DisplayMode(rawValue: saved) {
            self.displayMode = mode
        } else {
            let legacyGrid = UserDefaults.standard.bool(forKey: "libraryViewMode")
            self.displayMode = legacyGrid ? .grid : .list
        }
    }
    
    var isFiltered: Bool {
        selectedStatus != nil || showOnlyLoaned || sortOption != .dateAdded
    }
    
    func filteredBooks(_ books: [Book]) -> [Book] {
        let filtered = books.filter { book in
            let statusMatch = selectedStatus == nil || book.status == selectedStatus
            let searchMatch = book.matches(query: searchText)
            let loanMatch = !showOnlyLoaned || book.isLoaned
            return statusMatch && searchMatch && loanMatch
        }
        switch sortOption {
        case .dateAdded:
            return filtered
        case .name:
            return filtered.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .author:
            return filtered.sorted {
                let a1 = $0.authors.first ?? ""
                let a2 = $1.authors.first ?? ""
                return a1.localizedCompare(a2) == .orderedAscending
            }
        case .rating:
            return filtered.sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
        case .status:
            return filtered.sorted { $0.status.sortPriority < $1.status.sortPriority }
        case .lastRead:
            return filtered.sorted { ($0.lastReadDate ?? .distantPast) > ($1.lastReadDate ?? .distantPast) }
        case .series:
            return filtered.sorted { SeriesOrder.areBooksOrderedBefore($0, $1) }
        }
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
            let trimmed = book.publisher?.trimmingCharacters(in: .whitespaces) ?? ""
            let name = trimmed.isEmpty ? "Belirtilmemiş Yayınevi" : trimmed
            groups[name, default: []].append(book)
        }

        return groups.map { (title: $0.key, books: $0.value) }
            .sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    func groupedByCategory(_ books: [Book]) -> [(title: String, books: [Book])] {
        let filtered = filteredBooks(books)
        var groups = [String: [Book]]()

        for book in filtered {
            let trimmed = (book.genre ?? book.categories?.first)?.trimmingCharacters(in: .whitespaces) ?? ""
            let name = trimmed.isEmpty ? "Kategorisiz" : trimmed
            groups[name, default: []].append(book)
        }

        return groups.map { (title: $0.key, books: $0.value) }
            .sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    func groupedBySeries(_ books: [Book]) -> [(title: String, books: [Book])] {
        let filtered = filteredBooks(books)
        var seriesGroups = [String: [Book]]()
        var nonSeriesBooks: [Book] = []

        for book in filtered {
            let trimmed = book.series?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if trimmed.isEmpty {
                nonSeriesBooks.append(book)
            } else {
                seriesGroups[trimmed, default: []].append(book)
            }
        }

        var result: [(title: String, books: [Book])] = seriesGroups.map { key, groupBooks in
            let sortedBooks = groupBooks.sorted { SeriesOrder.areBooksOrderedBefore($0, $1) }
            return (title: key, books: sortedBooks)
        }.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }

        if !nonSeriesBooks.isEmpty {
            let sortedNonSeries = nonSeriesBooks.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
            result.append((title: "Serisiz", books: sortedNonSeries))
        }

        return result
    }
}
