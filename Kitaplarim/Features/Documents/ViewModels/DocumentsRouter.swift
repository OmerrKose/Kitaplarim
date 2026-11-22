//
//  DocumentsRouter.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import Observation

@Observable
final class DocumentsRouter {
    // Shared with ContentView so files opened from other apps ("Kitaplarım ile aç") land directly in the reader.
    var path: [ReaderDocument] = []

    /// Replaces the navigation stack with the reader for `document`.
    func open(_ document: ReaderDocument) {
        path = [document]
    }
}
