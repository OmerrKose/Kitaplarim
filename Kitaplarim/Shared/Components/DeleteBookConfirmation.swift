//
//  DeleteBookConfirmation.swift
//  Kitaplarim
//

import SwiftUI
import SwiftData

@MainActor
enum BookDeletionHelper {
    static func delete(book: Book, context: ModelContext) {
        HapticManager.notification(.warning)
        LibrarySyncService.shared.recordDeletion(bookId: book.id)
        context.delete(book)
        try? context.save()
        WidgetDataSyncService.shared.syncImmediately(context: context)
        Task {
            await LibrarySyncService.shared.sync(context: context)
        }
    }
}

struct DeleteBookConfirmationModifier: ViewModifier {
    @Binding var book: Book?
    let onConfirm: (Book) -> Void

    @State private var stagingBook: Book?

    init(book: Binding<Book?>, onConfirm: @escaping (Book) -> Void) {
        self._book = book
        self.onConfirm = onConfirm
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: book) { _, newBook in
                if let newBook {
                    stagingBook = newBook
                }
            }
            // Centered alert (not confirmationDialog): on iOS 26 a confirmation dialog becomes a
            // popover anchored to whatever view carries the modifier, which looked misplaced.
            .alert(
                "\"\(stagingBook?.title ?? book?.title ?? "")\" silinsin mi?",
                isPresented: Binding(
                    get: { book != nil },
                    set: { isPresented in
                        if !isPresented {
                            book = nil
                        }
                    }
                )
            ) {
                Button("Kitabı Sil", role: .destructive) {
                    if let target = stagingBook ?? book {
                        onConfirm(target)
                        stagingBook = nil
                        book = nil
                    }
                }
                Button("Vazgeç", role: .cancel) {
                    stagingBook = nil
                    book = nil
                }
            } message: {
                Text("Kitap, notları ve alıntılarıyla birlikte kalıcı olarak silinir.")
            }
    }
}

extension View {
    func deleteBookConfirmation(
        book: Binding<Book?>,
        onConfirm: @escaping (Book) -> Void
    ) -> some View {
        modifier(DeleteBookConfirmationModifier(book: book, onConfirm: onConfirm))
    }
}
