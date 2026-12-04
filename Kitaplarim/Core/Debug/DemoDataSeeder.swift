//
//  DemoDataSeeder.swift
//  Kitaplarim
//
//  DEBUG-only. Launch with `-demoData demo` (tidy sample) or `-demoData worst`
//  (realistic worst case: long Turkish titles, many authors, missing covers,
//  one-letter names, overdue loans, huge page counts) to review every screen.
//  The store is wiped and reseeded on each launch with the argument; without it nothing happens.
//

#if DEBUG
import Foundation
import SwiftData

@MainActor
enum DemoDataSeeder {
    static func seedIfRequested(into container: ModelContainer) {
        guard let mode = UserDefaults.standard.string(forKey: "demoData") else { return }
        let context = container.mainContext
        try? context.delete(model: ReadingSession.self)
        try? context.delete(model: Book.self)
        try? context.delete(model: LibraryList.self)

        let books = mode == "worst" ? worstCaseBooks() : demoBooks()
        books.forEach(context.insert)
        addSessions(to: books, context: context)

        let favourites = LibraryList(name: mode == "worst" ? "Yaz tatilinde okunacak uzun Rus klasikleri ve Türk edebiyatı" : "Favoriler", symbolName: "heart.fill")
        favourites.books = Array(books.prefix(4))
        let classics = LibraryList(name: mode == "worst" ? "Ç" : "Klasikler", symbolName: "books.vertical.fill")
        classics.books = Array(books.suffix(3))
        context.insert(favourites)
        context.insert(classics)
        if mode == "worst" { context.insert(LibraryList(name: "Boş liste")) }
        try? context.save()
    }

    private static func cover(_ isbn: String) -> URL? {
        URL(string: "https://covers.openlibrary.org/b/isbn/\(isbn)-M.jpg")
    }

    private static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
    }

    private static func demoBooks() -> [Book] {
        [
            Book(title: "Kürk Mantolu Madonna", authors: ["Sabahattin Ali"], isbn: "9789753638029", pageCount: 160, publisher: "Yapı Kredi Yayınları", thumbnailURL: cover("9789753638029"), genre: "Roman", status: .reading, addedDate: daysAgo(12), startedDate: daysAgo(6), currentPage: 92, lastReadDate: daysAgo(0)),
            Book(title: "Tutunamayanlar", authors: ["Oğuz Atay"], isbn: "9789754700114", pageCount: 724, publisher: "İletişim Yayınları", thumbnailURL: cover("9789754700114"), genre: "Roman", status: .read, addedDate: daysAgo(80), finishedDate: daysAgo(20), rating: 5, quotes: [BookQuote(text: "Hayatımın bir anlamı olmalı.", pageNumber: 112)], currentPage: 724),
            Book(title: "Saatleri Ayarlama Enstitüsü", authors: ["Ahmet Hamdi Tanpınar"], isbn: "9789754700558", pageCount: 382, publisher: "Dergâh Yayınları", thumbnailURL: cover("9789754700558"), genre: "Roman", status: .wantToRead, addedDate: daysAgo(3)),
            Book(title: "Suç ve Ceza", authors: ["Fyodor Dostoyevski"], pageCount: 687, publisher: "İş Bankası Kültür Yayınları", genre: "Klasik", translators: ["Mazlum Beyhan"], status: .read, addedDate: daysAgo(150), finishedDate: daysAgo(90), rating: 4, currentPage: 687),
            Book(title: "Simyacı", authors: ["Paulo Coelho"], pageCount: 188, publisher: "Can Yayınları", genre: "Roman", status: .didNotFinish, addedDate: daysAgo(40), rating: 2, currentPage: 61, loanedTo: "Ayşe", loanedAt: daysAgo(10), loanDueDate: daysAgo(-5)),
        ]
    }

    private static func worstCaseBooks() -> [Book] {
        [
            Book(title: "Sefiller: Birinci Cilt — Fantine, Cosette ve Paris'in Kaldırımları Üzerine Uzun Bir Anlatı", authors: ["Victor Marie Hugo", "Çev. Kandemir Konduk", "Ahmet Ümit Şahinbaş-Karaosmanoğlu"], pageCount: 1_488, publisher: "Türkiye İş Bankası Kültür Yayınları Hasan Âli Yücel Klasikler Dizisi", genre: "Dünya Klasikleri", series: "Sefiller", seriesNumber: "1", status: .reading, addedDate: daysAgo(30), startedDate: daysAgo(28), currentPage: 1_487, lastReadDate: daysAgo(0)),
            Book(title: "O", authors: ["J"], pageCount: 1, status: .reading, addedDate: daysAgo(1), currentPage: 0),
            Book(title: "İnce Memed 1 · 2 · 3 · 4 (Toplu Basım, Gözden Geçirilmiş Yeni Baskı)", authors: ["Yaşar Kemal"], pageCount: nil, publisher: nil, genre: nil, status: .wantToRead, addedDate: daysAgo(2)),
            Book(title: "Dönüşüm", authors: [], pageCount: 96, status: .read, addedDate: daysAgo(400), finishedDate: daysAgo(365), rating: 1, quotes: (1...12).map { BookQuote(text: String(repeating: "Gregor Samsa bir sabah huzursuz düşlerinden uyandığında, kendini yatağında dev bir böceğe dönüşmüş buldu. ", count: $0 % 3 + 1), pageNumber: $0 * 7) }, currentPage: 96),
            Book(title: "Bartholomew Fitzgerald-Northwind'in Bilinmeyen Mektupları", authors: ["Aleksandra Wiśniewska-Kowalczyk"], pageCount: 9_999, publisher: "Yayınları", status: .didNotFinish, addedDate: daysAgo(90), rating: 3, personalNotes: String(repeating: "Çok uzun bir not. ", count: 40), currentPage: 3_210, loanedTo: "Mehmet Ali Birand Kültür ve Sanat Vakfı Kütüphanesi", loanedAt: daysAgo(60), loanDueDate: daysAgo(14)),
            Book(title: "Война и мир", authors: ["Лев Николаевич Толстой"], pageCount: 1_225, languages: ["rus"], status: .read, addedDate: daysAgo(10), finishedDate: daysAgo(1), rating: 5, currentPage: 1_225),
        ]
    }

    private static func addSessions(to books: [Book], context: ModelContext) {
        guard let reading = books.first(where: { $0.status == .reading }) else { return }
        for day in 0..<9 {
            let start = max(0, (reading.currentPage ?? 0) - (9 - day) * 8)
            let session = ReadingSession(date: daysAgo(day), durationSeconds: Double(900 + day * 240), startPage: start, endPage: start + 8, book: reading)
            context.insert(session)
        }
    }
}

// MARK: - Debug Routes
/// `-debugRoute <name>` opens a screen on launch so screenshots can reach pushed pages and sheets.
enum DebugRoute {
    static var current: String? { UserDefaults.standard.string(forKey: "debugRoute") }
}
#endif
