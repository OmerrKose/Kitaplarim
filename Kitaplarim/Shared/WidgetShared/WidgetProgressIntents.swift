//
//  WidgetProgressIntents.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation
import AppIntents

public struct IncrementReadingProgressIntent: AppIntent {
    public static var title: LocalizedStringResource = "Sayfa İlerlemesini Kaydet"
    public static var description = IntentDescription("Okunan kitap sayfasına ekleme yapar.")

    @Parameter(title: "Kitap ID")
    public var bookIdString: String

    @Parameter(title: "Eklenecek Sayfa")
    public var pageDelta: Int

    public init() {
        self.bookIdString = ""
        self.pageDelta = 10
    }

    public init(bookId: UUID, delta: Int = 10) {
        self.bookIdString = bookId.uuidString
        self.pageDelta = delta
    }

    @MainActor
    public func perform() async throws -> some IntentResult {
        if let uuid = UUID(uuidString: bookIdString) {
            WidgetDataSyncService.shared.incrementPage(bookId: uuid, by: pageDelta)
        }
        return .result()
    }
}
