//
//  LiveReorder.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import UniformTypeIdentifiers

// MARK: - Pure Reorder Mathematics

enum LiveReorderMath {

    /// Computes the SwiftUI `toOffset` parameter required for `Array.move(fromOffsets:toOffset:)`
    /// so that moving an element from `fromIndex` results in it occupying `toIndex`.
    static func destinationOffset(from fromIndex: Int, to toIndex: Int) -> Int {
        toIndex > fromIndex ? toIndex + 1 : toIndex
    }

    /// Moves the element at `fromIndex` to `toIndex` in place.
    /// If indices are identical or out of bounds, the array is left unchanged.
    static func moveItem<T>(in array: inout [T], from fromIndex: Int, to toIndex: Int) {
        guard array.indices.contains(fromIndex),
              array.indices.contains(toIndex),
              fromIndex != toIndex else {
            return
        }
        let element = array.remove(at: fromIndex)
        array.insert(element, at: toIndex)
    }

    /// Returns a new array with the element at `fromIndex` moved to `toIndex`.
    static func movingItem<T>(in array: [T], from fromIndex: Int, to toIndex: Int) -> [T] {
        var copy = array
        moveItem(in: &copy, from: fromIndex, to: toIndex)
        return copy
    }

    /// Moves the element with `draggingID` to the position currently occupied by `targetID`.
    @discardableResult
    static func moveItem<T: Identifiable>(in array: inout [T], draggingID: T.ID, targetID: T.ID) -> Bool {
        guard draggingID != targetID,
              let fromIndex = array.firstIndex(where: { $0.id == draggingID }),
              let toIndex = array.firstIndex(where: { $0.id == targetID }) else {
            return false
        }
        moveItem(in: &array, from: fromIndex, to: toIndex)
        return true
    }

    /// Returns a new array with the element with `draggingID` moved to `targetID`.
    static func movingItem<T: Identifiable>(in array: [T], draggingID: T.ID, targetID: T.ID) -> [T] {
        var copy = array
        moveItem(in: &copy, draggingID: draggingID, targetID: targetID)
        return copy
    }
}

// MARK: - Generic Reorder Drop Delegate

/// A drop delegate that coordinates live reordering of identifiable items.
///
/// Rows slide to make room inside `withAnimation(.snappy)` as the drag cursor enters
/// new rows. Returning `DropProposal(operation: .move)` avoids copy badges, and
/// `performDrop` commits the working order once.
struct ReorderDropDelegate<Item: Identifiable>: DropDelegate {
    private let targetItem: Item?
    @Binding private var items: [Item]
    @Binding private var draggingItem: Item?
    private let animation: Animation
    private let onCommit: (([Item]) -> Void)?

    /// Row-level delegate: slides the dragged item to this row's position on `dropEntered`.
    init(
        item: Item,
        items: Binding<[Item]>,
        draggingItem: Binding<Item?>,
        animation: Animation = .snappy,
        onCommit: (([Item]) -> Void)? = nil
    ) {
        self.targetItem = item
        self._items = items
        self._draggingItem = draggingItem
        self.animation = animation
        self.onCommit = onCommit
    }

    /// Container-level delegate: handles drops outside specific rows (e.g. background/padding),
    /// clearing `draggingItem` and committing the current working order so no card stays dimmed.
    init(
        items: Binding<[Item]>,
        draggingItem: Binding<Item?>,
        animation: Animation = .snappy,
        onCommit: (([Item]) -> Void)? = nil
    ) {
        self.targetItem = nil
        self._items = items
        self._draggingItem = draggingItem
        self.animation = animation
        self.onCommit = onCommit
    }

    func dropEntered(info: DropInfo) {
        guard let targetItem,
              let dragging = draggingItem,
              dragging.id != targetItem.id else {
            return
        }

        guard let fromIndex = items.firstIndex(where: { $0.id == dragging.id }),
              let toIndex = items.firstIndex(where: { $0.id == targetItem.id }),
              fromIndex != toIndex else {
            return
        }

        withAnimation(animation) {
            LiveReorderMath.moveItem(in: &items, from: fromIndex, to: toIndex)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        let currentItems = items
        draggingItem = nil
        onCommit?(currentItems)
        HapticManager.impact(.light)
        return true
    }
}

// MARK: - Conditional View Modifiers

extension View {
    @ViewBuilder
    func searchableIf(
        _ condition: Bool,
        text: Binding<String>,
        placement: SearchFieldPlacement = .navigationBarDrawer(displayMode: .automatic),
        prompt: LocalizedStringKey
    ) -> some View {
        if condition {
            self.searchable(text: text, placement: placement, prompt: prompt)
        } else {
            self
        }
    }
}
