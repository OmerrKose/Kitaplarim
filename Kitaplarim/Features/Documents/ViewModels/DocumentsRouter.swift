//
//  DocumentsRouter.swift
//  Kitaplarim
//

import Observation

/// Navigation state of the Files tab, shared with ContentView so files opened from other apps
/// ("Kitaplarım ile aç") land directly in the reader.
@Observable
final class DocumentsRouter {
    var path: [ReaderDocument] = []

    func open(_ document: ReaderDocument) {
        path = [document]
    }
}
