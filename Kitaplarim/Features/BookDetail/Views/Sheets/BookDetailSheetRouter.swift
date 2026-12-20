//
//  BookDetailSheetRouter.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import SwiftUI

enum BookDetailSheet: Identifiable {
    case edit
    case ocrScanner
    case readingSession
    case bookShare
    case quoteShare(BookQuote)
    case celebration
    case loanBook

    var id: String {
        switch self {
        case .edit: return "edit"
        case .ocrScanner: return "ocrScanner"
        case .readingSession: return "readingSession"
        case .bookShare: return "bookShare"
        case .quoteShare(let q): return "quote_\(q.id)"
        case .celebration: return "celebration"
        case .loanBook: return "loanBook"
        }
    }
}

struct BookDetailSheetModifier: ViewModifier {
    @Binding var sheet: BookDetailSheet?
    @Bindable var book: Book
    @State private var queuedSheet: BookDetailSheet?

    func body(content: Content) -> some View {
        content
            .sheet(item: $sheet, onDismiss: {
                if let next = queuedSheet {
                    queuedSheet = nil
                    sheet = next
                }
            }) { item in
                Group {
                    switch item {
                    case .edit:
                        BookFormView(book: book)
                    case .ocrScanner:
                        OCRScannerView(
                            bookTitle: book.title,
                            defaultPage: book.currentPage
                        ) { newQuote in
                            withAnimation {
                                if book.quotes == nil { book.quotes = [] }
                                book.quotes?.append(newQuote)
                                book.updatedAt = Date()
                            }
                        }
                    case .readingSession:
                        ReadingSessionSheet(book: book, onComplete: {
                            queuedSheet = .celebration
                        })
                    case .bookShare:
                        BookShareSheet(book: book)
                    case .quoteShare(let quote):
                        QuoteShareSheet(quote: quote, book: book)
                    case .celebration:
                        BookCompletionCelebrationSheet(book: book, onShare: {
                            queuedSheet = .bookShare
                        })
                    case .loanBook:
                        LoanBookSheet(book: book)
                    }
                }
                .appColorScheme()
            }
    }
}

extension View {
    func bookDetailSheets(sheet: Binding<BookDetailSheet?>, book: Book) -> some View {
        modifier(BookDetailSheetModifier(sheet: sheet, book: book))
    }
}
