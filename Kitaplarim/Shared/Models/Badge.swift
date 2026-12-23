//
//  Badge.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import Foundation
import SwiftData

enum BadgeCategory: String, Codable, CaseIterable, Identifiable {
    case milestone = "Milestone"
    case reading = "Reading"
    case library = "Library"
    case exploration = "Exploration"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .milestone:   return "Kilometre Taşları"
        case .reading:     return "Okuma Serisi"
        case .library:     return "Kütüphane"
        case .exploration: return "Keşif"
        }
    }
}

struct Badge: Identifiable, Equatable {
    let id: String
    let title: String
    let description: String
    let iconName: String
    let category: BadgeCategory
    let isUnlocked: Bool
    let currentProgress: Int
    let targetProgress: Int
    var unlockedAt: Date? = nil

    var progressFraction: Double {
        guard targetProgress > 0 else { return 0 }
        return min(1.0, Double(currentProgress) / Double(targetProgress))
    }

    static func allBadges(for books: [Book]) -> [Badge] {
        let readBooks = books.filter { $0.status == .read }
        let readCount = readBooks.count
        let totalBooksCount = books.count

        // Calculate total pages read
        let totalPagesRead = books.reduce(0) { sum, book in
            if book.status == .read {
                return sum + (book.pageCount ?? 0)
            } else if book.status == .reading {
                return sum + (book.currentPage ?? 0)
            }
            return sum
        }

        // Count books with pageCount >= 500
        let thickBooksCount = readBooks.filter { ($0.pageCount ?? 0) >= 500 }.count

        // Count unique genres/categories
        let uniqueCategories = Set(readBooks.flatMap { $0.safeCategories + ($0.genre != nil ? [$0.genre!] : []) })
        let categoriesCount = uniqueCategories.count

        // Count rated books
        let ratedBooksCount = readBooks.filter { $0.rating != nil && $0.rating! > 0 }.count

        return [
            // Milestone
            Badge(
                id: "first_step",
                title: "İlk Adım",
                description: "İlk kitabını tamamla",
                iconName: "flag.fill",
                category: .milestone,
                isUnlocked: readCount >= 1,
                currentProgress: readCount,
                targetProgress: 1
            ),
            Badge(
                id: "bookworm_5",
                title: "Kitap Kurdu",
                description: "5 kitap tamamla",
                iconName: "book.closed.fill",
                category: .milestone,
                isUnlocked: readCount >= 5,
                currentProgress: readCount,
                targetProgress: 5
            ),
            Badge(
                id: "bibliophile_10",
                title: "Kitap Tutkunu",
                description: "10 kitap tamamla",
                iconName: "books.vertical.fill",
                category: .milestone,
                isUnlocked: readCount >= 10,
                currentProgress: readCount,
                targetProgress: 10
            ),
            Badge(
                id: "master_reader_25",
                title: "Usta Okur",
                description: "25 kitap tamamla",
                iconName: "crown.fill",
                category: .milestone,
                isUnlocked: readCount >= 25,
                currentProgress: readCount,
                targetProgress: 25
            ),

            // Reading
            Badge(
                id: "page_turner_1000",
                title: "Sayfa Canavarı",
                description: "Toplam 1,000 sayfa oku",
                iconName: "doc.text.fill",
                category: .reading,
                isUnlocked: totalPagesRead >= 1000,
                currentProgress: totalPagesRead,
                targetProgress: 1000
            ),
            Badge(
                id: "marathoner",
                title: "Maratoncu",
                description: "500+ sayfalık kalın bir kitap bitir",
                iconName: "flame.fill",
                category: .reading,
                isUnlocked: thickBooksCount >= 1,
                currentProgress: thickBooksCount,
                targetProgress: 1
            ),

            // Library
            Badge(
                id: "collector_10",
                title: "Kütüphaneci",
                description: "Kütüphanene 10 kitap ekle",
                iconName: "archivebox.fill",
                category: .library,
                isUnlocked: totalBooksCount >= 10,
                currentProgress: totalBooksCount,
                targetProgress: 10
            ),
            Badge(
                id: "critic",
                title: "Eleştirmen",
                description: "5 kitaba yıldız puanı ver",
                iconName: "star.fill",
                category: .library,
                isUnlocked: ratedBooksCount >= 5,
                currentProgress: ratedBooksCount,
                targetProgress: 5
            ),

            // Exploration
            Badge(
                id: "genre_explorer",
                title: "Tür Kaşifi",
                description: "3 farklı kategoriden kitap oku",
                iconName: "compass.drawing",
                category: .exploration,
                isUnlocked: categoriesCount >= 3,
                currentProgress: categoriesCount,
                targetProgress: 3
            )
        ]
    }

    /// Derives the historical unlock date for a badge purely from book timestamps, or nil if not derivable.
    static func deriveUnlockDate(for badgeId: String, books: [Book]) -> Date? {
        let datedRead = books
            .filter { $0.status == .read && $0.finishedDate != nil }
            .sorted { ($0.finishedDate ?? .distantPast) < ($1.finishedDate ?? .distantPast) }

        switch badgeId {
        case "first_step":
            return datedRead.count >= 1 ? datedRead[0].finishedDate : nil
        case "bookworm_5":
            return datedRead.count >= 5 ? datedRead[4].finishedDate : nil
        case "bibliophile_10":
            return datedRead.count >= 10 ? datedRead[9].finishedDate : nil
        case "master_reader_25":
            return datedRead.count >= 25 ? datedRead[24].finishedDate : nil
        case "marathoner":
            return datedRead.first { ($0.pageCount ?? 0) >= 500 }?.finishedDate
        case "page_turner_1000":
            var cumulative = 0
            for book in datedRead {
                cumulative += book.pageCount ?? 0
                if cumulative >= 1000 {
                    return book.finishedDate
                }
            }
            return nil
        case "collector_10":
            let byAdded = books.sorted { $0.addedDate < $1.addedDate }
            return byAdded.count >= 10 ? byAdded[9].addedDate : nil
        case "genre_explorer":
            var seen = Set<String>()
            for book in datedRead {
                let cats = book.safeCategories + (book.genre != nil ? [book.genre!] : [])
                for c in cats {
                    let trimmed = c.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty {
                        seen.insert(trimmed)
                    }
                }
                if seen.count >= 3 {
                    return book.finishedDate
                }
            }
            return nil
        case "critic":
            // Rating timestamps are not recorded.
            return nil
        default:
            return nil
        }
    }

    /// Persists unlock dates in SwiftData for unlocked badges and removes records if a badge relocks.
    @MainActor
    static func syncUnlocks(
        badges: [Badge],
        books: [Book],
        context: ModelContext,
        now: Date = Date()
    ) -> [Badge] {
        let existing = (try? context.fetch(FetchDescriptor<BadgeUnlock>())) ?? []
        var byId = Dictionary(uniqueKeysWithValues: existing.map { ($0.badgeId, $0) })
        var mutated = false

        let resolved: [Badge] = badges.map { badge in
            var copy = badge
            if badge.isUnlocked {
                if let record = byId[badge.id] {
                    copy.unlockedAt = record.unlockedAt
                } else {
                    let date = deriveUnlockDate(for: badge.id, books: books) ?? now
                    let record = BadgeUnlock(badgeId: badge.id, unlockedAt: date, updatedAt: now)
                    context.insert(record)
                    byId[badge.id] = record
                    copy.unlockedAt = date
                    mutated = true
                }
            } else if let record = byId[badge.id] {
                context.delete(record)
                byId.removeValue(forKey: badge.id)
                mutated = true
            }
            return copy
        }

        if mutated {
            try? context.save()
        }
        return resolved
    }
}
