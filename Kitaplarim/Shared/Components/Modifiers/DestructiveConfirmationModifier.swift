//
//  DestructiveConfirmationModifier.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

public struct ItemDestructiveConfirmationModifier<T>: ViewModifier {
    @Binding var item: T?
    let title: (T) -> String
    let message: ((T) -> String)?
    let confirmTitle: String
    let cancelTitle: String
    let action: (T) -> Void

    @State private var stagingItem: T?

    public init(
        item: Binding<T?>,
        title: @escaping (T) -> String,
        message: ((T) -> String)? = nil,
        confirmTitle: String = "Sil",
        cancelTitle: String = "Vazgeç",
        action: @escaping (T) -> Void
    ) {
        self._item = item
        self.title = title
        self.message = message
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
        self.action = action
    }

    public func body(content: Content) -> some View {
        content
            .onChange(of: item != nil) { _, hasItem in
                if let current = item {
                    stagingItem = current
                }
            }
            // Centered alert (not confirmationDialog): on iOS 26 a confirmation dialog becomes a
            // popover anchored to whatever view carries the modifier, which looked misplaced.
            .alert(
                (stagingItem ?? item).map(title) ?? "",
                isPresented: Binding(
                    get: { item != nil },
                    set: { isPresented in
                        if !isPresented {
                            item = nil
                        }
                    }
                )
            ) {
                Button(confirmTitle, role: .destructive) {
                    if let target = stagingItem ?? item {
                        action(target)
                        stagingItem = nil
                        item = nil
                    }
                }
                Button(cancelTitle, role: .cancel) {
                    stagingItem = nil
                    item = nil
                }
            } message: {
                if let msgFunc = message, let target = stagingItem ?? item {
                    Text(msgFunc(target))
                }
            }
    }
}

public struct IsPresentedDestructiveConfirmationModifier: ViewModifier {
    @Binding var isPresented: Bool
    let title: String
    let message: String?
    let confirmTitle: String
    let cancelTitle: String
    let action: () -> Void

    public init(
        isPresented: Binding<Bool>,
        title: String,
        message: String? = nil,
        confirmTitle: String = "Sil",
        cancelTitle: String = "Vazgeç",
        action: @escaping () -> Void
    ) {
        self._isPresented = isPresented
        self.title = title
        self.message = message
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
        self.action = action
    }

    public func body(content: Content) -> some View {
        content
            .alert(
                title,
                isPresented: $isPresented
            ) {
                Button(confirmTitle, role: .destructive) {
                    action()
                }
                Button(cancelTitle, role: .cancel) {}
            } message: {
                if let message {
                    Text(message)
                }
            }
    }
}

extension View {
    public func destructiveConfirmation<T>(
        item: Binding<T?>,
        title: @escaping (T) -> String,
        message: ((T) -> String)? = nil,
        confirmTitle: String = "Sil",
        cancelTitle: String = "Vazgeç",
        action: @escaping (T) -> Void
    ) -> some View {
        modifier(
            ItemDestructiveConfirmationModifier(
                item: item,
                title: title,
                message: message,
                confirmTitle: confirmTitle,
                cancelTitle: cancelTitle,
                action: action
            )
        )
    }

    public func destructiveConfirmation<T>(
        item: Binding<T?>,
        title: String,
        message: ((T) -> String)? = nil,
        confirmTitle: String = "Sil",
        cancelTitle: String = "Vazgeç",
        action: @escaping (T) -> Void
    ) -> some View {
        destructiveConfirmation(
            item: item,
            title: { _ in title },
            message: message,
            confirmTitle: confirmTitle,
            cancelTitle: cancelTitle,
            action: action
        )
    }

    public func destructiveConfirmation(
        isPresented: Binding<Bool>,
        title: String,
        message: String? = nil,
        confirmTitle: String = "Sil",
        cancelTitle: String = "Vazgeç",
        action: @escaping () -> Void
    ) -> some View {
        modifier(
            IsPresentedDestructiveConfirmationModifier(
                isPresented: isPresented,
                title: title,
                message: message,
                confirmTitle: confirmTitle,
                cancelTitle: cancelTitle,
                action: action
            )
        )
    }

    /// Standard "delete this book" confirmation shared by every screen that can delete a book.
    func bookDeletionConfirmation(item: Binding<Book?>, onDelete: @escaping (Book) -> Void) -> some View {
        destructiveConfirmation(
            item: item,
            title: { (book: Book) in "\"\(book.title)\" silinsin mi?" },
            message: { (_: Book) in "Kitap, notları ve alıntılarıyla birlikte kalıcı olarak silinir." },
            confirmTitle: "Kitabı Sil",
            action: onDelete
        )
    }
}
