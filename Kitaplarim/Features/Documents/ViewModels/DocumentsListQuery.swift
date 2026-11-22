//
//  DocumentsListQuery.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import Foundation

enum DocumentsFilter: String, CaseIterable, Identifiable {
    case all, reading, finished, unopened

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "Tümü"
        case .reading: "Okunuyor"
        case .finished: "Bitti"
        case .unopened: "Yeni"
        }
    }

    /// Whether `document` belongs in this filter's list.
    func includes(_ document: ReaderDocument) -> Bool {
        switch self {
        case .all: true
        case .reading: document.lastOpenedAt != nil && !document.isFinished
        case .finished: document.isFinished
        case .unopened: document.lastOpenedAt == nil
        }
    }
}

enum DocumentsSort: String, CaseIterable, Identifiable {
    case lastOpened, added, title

    var id: Self { self }

    var title: String {
        switch self {
        case .lastOpened: "Son açılan"
        case .added: "Eklenme tarihi"
        case .title: "Ad"
        }
    }
}

enum DocumentsListQuery {
    /// Filters by `filter` and title search, then orders by `sort`.
    static func apply(
        to documents: [ReaderDocument],
        filter: DocumentsFilter,
        sort: DocumentsSort,
        searchText: String
    ) -> [ReaderDocument] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        let filtered = documents.filter { document in
            filter.includes(document)
                && (query.isEmpty || document.title.localizedStandardContains(query))
        }
        return filtered.sorted { lhs, rhs in
            switch sort {
            case .lastOpened:
                // Never-opened files go last, newest additions first among them.
                switch (lhs.lastOpenedAt, rhs.lastOpenedAt) {
                case let (l?, r?): return l > r
                case (.some, nil): return true
                case (nil, .some): return false
                case (nil, nil): return lhs.addedAt > rhs.addedAt
                }
            case .added:
                return lhs.addedAt > rhs.addedAt
            case .title:
                return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
            }
        }
    }

    /// Most recently opened document that isn't finished: the "continue reading" candidate.
    static func continueCandidate(in documents: [ReaderDocument]) -> ReaderDocument? {
        documents
            .filter { $0.lastOpenedAt != nil && !$0.isFinished }
            .max { ($0.lastOpenedAt ?? .distantPast) < ($1.lastOpenedAt ?? .distantPast) }
    }
}
