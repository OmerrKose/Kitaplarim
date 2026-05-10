//
//  OpenLibraryModels.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.02.2026.
//

import Foundation

// MARK: - API Error

enum APIError: Error {
    case invalidURL
    case requestFailed
    case decodingFailed
    case httpError(Int)  // HTTP durum kodu ile hata (ör. 403 kota, 429 rate limit)

    var localizedDescription: String {
        switch self {
        case .invalidURL:        return "Geçersiz URL."
        case .requestFailed:     return "İstek başarısız."
        case .decodingFailed:    return "Veri çözümlenemedi."
        case .httpError(let code):
            switch code {
            case 403: return "Google Books API kota sınırına ulaşıldı (HTTP 403). Manuel arama deneyin."
            case 429: return "Çok fazla istek gönderildi, biraz bekleyin (HTTP 429)."
            case 500...599: return "Sunucu hatası (HTTP \(code)). Lütfen tekrar deneyin."
            default: return "HTTP Hata \(code). Lütfen tekrar deneyin."
            }
        }
    }
}

// MARK: - Search Response Models

struct OpenLibrarySearchResponse: Codable {
    let numFound: Int
    let docs: [OpenLibrarySearchDoc]
}

struct OpenLibrarySearchDoc: Codable {
    let key: String
    let title: String
    let author_name: [String]?
    let cover_i: Int?
    let first_publish_year: Int?
    let number_of_pages_median: Int?
    let publisher: [String]?
    let isbn: [String]?
    let subject: [String]?

    func toBookItem() -> BookItem {
        let coverURL: URL? = {
            guard let coverId = cover_i else { return nil }
            return URL(string: "https://covers.openlibrary.org/b/id/\(coverId)-M.jpg")
        }()
        let isbn13 = isbn?.first(where: { $0.count == 13 && ($0.hasPrefix("978") || $0.hasPrefix("979")) })
        return BookItem(
            id: key,
            title: title,
            authors: author_name ?? [],
            description: nil,
            publisher: publisher?.first,
            publishedDate: first_publish_year.map { String($0) },
            pageCount: number_of_pages_median,
            genre: subject?.first,
            thumbnailURL: coverURL,
            isbn13: isbn13
        )
    }
}

// MARK: - ISBN Lookup Response Models

struct OpenLibraryBookData: Codable {
    let title: String
    let authors: [OpenLibraryAuthor]?
    let number_of_pages: Int?
    let publishers: [OpenLibraryPublisher]?
    let publish_date: String?
    let cover: OpenLibraryCover?
    let subjects: [OpenLibrarySubject]?
    let identifiers: OpenLibraryIdentifiers?

    func toBookItem(isbn: String) -> BookItem {
        let coverURL = cover.flatMap { URL(string: $0.medium ?? $0.large ?? $0.small ?? "") }
        let isbn13 = identifiers?.isbn_13?.first ?? isbn
        return BookItem(
            id: "ISBN:\(isbn)",
            title: title,
            authors: authors?.map { $0.name } ?? [],
            description: nil,
            publisher: publishers?.first?.name,
            publishedDate: publish_date,
            pageCount: number_of_pages,
            genre: subjects?.first?.name,
            thumbnailURL: coverURL,
            isbn13: isbn13
        )
    }
}

struct OpenLibraryAuthor: Codable {
    let name: String
    let url: String?
}

struct OpenLibraryPublisher: Codable {
    let name: String
}

struct OpenLibraryCover: Codable {
    let small: String?
    let medium: String?
    let large: String?
}

struct OpenLibrarySubject: Codable {
    let name: String
    let url: String?
}

struct OpenLibraryIdentifiers: Codable {
    let isbn_10: [String]?
    let isbn_13: [String]?
    let openlibrary: [String]?
}
