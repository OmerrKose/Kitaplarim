//
//  ListMembership.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import SwiftUI
import SwiftData

/// Centralized manager for handling `Book` and `LibraryList` many-to-many relationship updates,
/// ensuring both inverse relationship sides, `updatedAt` timestamps, persistence, and sync/widget side effects
/// remain completely consistent.
@MainActor
enum ListMembership {

    /// Adds multiple books to a list.
    static func add(books: [Book], to list: LibraryList, in context: ModelContext) {
        guard !books.isEmpty else { return }
        var hasChanges = false

        for book in books {
            let alreadyInList = (list.books?.contains(where: { $0.id == book.id }) ?? false) ||
                                (book.lists?.contains(where: { $0.id == list.id }) ?? false)
            if !alreadyInList {
                if list.books == nil { list.books = [] }
                list.books?.append(book)

                if book.lists == nil { book.lists = [] }
                book.lists?.append(list)

                if !list.bookOrder.contains(book.id) {
                    list.bookOrder.append(book.id)
                }

                book.updatedAt = Date()
                hasChanges = true
            }
        }

        guard hasChanges else { return }
        persistAndSync(context: context)
        HapticManager.notification(.success)
    }

    /// Adds a single book to a list.
    static func add(book: Book, to list: LibraryList, in context: ModelContext) {
        add(books: [book], to: list, in: context)
    }

    /// Removes multiple books from a list.
    static func remove(books: [Book], from list: LibraryList, in context: ModelContext) {
        guard !books.isEmpty else { return }
        var hasChanges = false

        for book in books {
            let inList = (list.books?.contains(where: { $0.id == book.id }) ?? false) ||
                         (book.lists?.contains(where: { $0.id == list.id }) ?? false)
            if inList {
                list.books?.removeAll(where: { $0.id == book.id })
                book.lists?.removeAll(where: { $0.id == list.id })
                list.bookOrder.removeAll(where: { $0 == book.id })
                book.updatedAt = Date()
                hasChanges = true
            }
        }

        guard hasChanges else { return }
        persistAndSync(context: context)
        HapticManager.impact(.medium)
    }

    /// Removes a single book from a list.
    static func remove(book: Book, from list: LibraryList, in context: ModelContext) {
        remove(books: [book], from: list, in: context)
    }

    /// Toggles list membership for a book with animation and selection haptic.
    /// Follows the exact pattern from BookDetailView.toggleList.
    @discardableResult
    static func toggle(book: Book, in list: LibraryList, in context: ModelContext) -> Bool {
        var isNowInList = false
        withAnimation(.easeInOut(duration: 0.2)) {
            if let index = book.lists?.firstIndex(where: { $0.id == list.id }) {
                book.lists?.remove(at: index)
                list.books?.removeAll(where: { $0.id == book.id })
                list.bookOrder.removeAll(where: { $0 == book.id })
                isNowInList = false
            } else {
                if book.lists == nil { book.lists = [] }
                book.lists?.append(list)
                if list.books == nil { list.books = [] }
                if !(list.books?.contains(where: { $0.id == book.id }) ?? false) {
                    list.books?.append(book)
                }
                if !list.bookOrder.contains(book.id) {
                    list.bookOrder.append(book.id)
                }
                isNowInList = true
            }
        }

        persistAndSync(context: context)
        HapticManager.selection()
        return isNowInList
    }

    /// Checks if a book is a member of the given list.
    static func isMember(book: Book, of list: LibraryList) -> Bool {
        (book.lists?.contains(where: { $0.id == list.id }) ?? false) ||
        (list.books?.contains(where: { $0.id == book.id }) ?? false)
    }

    // MARK: - Internal Persistence & Sync Side Effects

    private static func persistAndSync(context: ModelContext) {
        do {
            try context.save()
        } catch {
            AppLog.persistence.error("Failed to save ModelContext in ListMembership: \(error.localizedDescription)")
        }

        // Widget sync
        WidgetDataSyncService.shared.sync(context: context)

        // Backend backup/sync
        Task {
            await LibrarySyncService.shared.sync(context: context)
        }
    }
}
