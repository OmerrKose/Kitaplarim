import SwiftUI
import Observation

@Observable
final class LibraryViewModel {
    // Filter & Sort State
    var selectedStatus: ReadingStatus? = nil
    var selectedGenre: String? = nil
    var searchText: String = ""
    var sortOption: SortOption = .dateAdded
    var isGridMode: Bool
    
    // Sheet state
    var showScannerSheet = false
    var showScannedList = false
    var showManualEntry = false
    var showCameraDeniedAlert = false
    
    enum SortOption: String, CaseIterable {
        case dateAdded = "Date Added"
        case name      = "Name"
        case rating    = "Rating"
        case manual    = "Manuel Sıra"
    }
    
    init() {
        // Read AppStorage value
        self.isGridMode = UserDefaults.standard.bool(forKey: "libraryViewMode")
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
        withAnimation(.easeInOut(duration: 0.25)) { isGridMode.toggle() }
        UserDefaults.standard.set(isGridMode, forKey: "libraryViewMode")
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
}
