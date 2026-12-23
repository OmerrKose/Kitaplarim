//
//  ListsViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import SwiftUI
import SwiftData
import Observation

@Observable
final class ListsViewModel {
    var searchText: String = ""
    var isGridMode: Bool
    var showCreateAlert = false
    var newListName = ""
    var listToEdit: LibraryList? = nil
    var listToDelete: LibraryList? = nil
    var listToAddBooks: LibraryList? = nil
    var showDuplicateNameAlert = false
    
    init() {
        self.isGridMode = UserDefaults.standard.bool(forKey: "listsViewIsGrid")
    }
    
    /// Lists whose name or any of whose books match the search text; all lists when the search is empty.
    func filteredLists(_ lists: [LibraryList]) -> [LibraryList] {
        guard let query = BookSearchQuery(searchText) else { return lists }
        return lists.filter { list in
            query.matchesText(list.name) || (list.books?.contains { query.matches($0) } ?? false)
        }
    }
    
    func toggleGridMode() {
        withAnimation(.easeInOut(duration: 0.25)) { isGridMode.toggle() }
        UserDefaults.standard.set(isGridMode, forKey: "listsViewIsGrid")
    }
    
    func tryCreateList(existingLists: [LibraryList], context: ModelContext) {
        let trimmed = newListName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty && trimmed.count <= LibraryList.maxNameLength else { return }
        if existingLists.contains(where: { $0.name.lowercased() == trimmed.lowercased() }) {
            showDuplicateNameAlert = true
        } else {
            createList(existingLists: existingLists, context: context)
        }
    }
    
    func createList(existingLists: [LibraryList], context: ModelContext) {
        let trimmed = newListName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty && trimmed.count <= LibraryList.maxNameLength else { return }
        let list = LibraryList(name: trimmed)
        list.sortOrder = (existingLists.map(\.sortOrder).max() ?? -1) + 1
        context.insert(list)
        newListName = ""
        ListSyncHelper.saveAndSync(context: context, logMessage: "Failed to save context when creating list")
        HapticManager.notification(.success)
    }
    
    func deleteList(_ list: LibraryList, context: ModelContext) {
        if let books = list.books {
            for book in books {
                book.lists?.removeAll(where: { $0.id == list.id })
                book.updatedAt = Date()
            }
        }
        LibrarySyncService.shared.recordDeletion(kind: .list, id: list.id)
        withAnimation { context.delete(list) }
        ListSyncHelper.saveAndSync(context: context, logMessage: "Failed to save context when deleting list")
        HapticManager.notification(.warning)
    }
    
    func persistOrder(_ lists: [LibraryList], context: ModelContext? = nil) {
        for (index, list) in lists.enumerated() {
            list.sortOrder = index
            list.touch()
        }
        if let context {
            ListSyncHelper.saveAndSync(context: context, logMessage: "Failed to save reordered lists")
        }
    }
}
