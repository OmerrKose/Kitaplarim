//
//  ServiceContainer.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import SwiftUI

/// Simple service container for dependency injection via @Environment.
struct ServiceContainer {
    let bookSearchService: BookSearchService
    
    static let live = ServiceContainer(
        bookSearchService: BookSearchService()
    )
    
    static let preview = ServiceContainer(
        bookSearchService: BookSearchService() // Could use a mock in future
    )
}

// MARK: - Environment Key

private struct ServiceContainerKey: EnvironmentKey {
    static let defaultValue = ServiceContainer.live
}

extension EnvironmentValues {
    var services: ServiceContainer {
        get { self[ServiceContainerKey.self] }
        set { self[ServiceContainerKey.self] = newValue }
    }
}
