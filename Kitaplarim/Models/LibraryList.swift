//
//  LibraryList.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import Foundation
import SwiftData

@Model
final class LibraryList {
    static let maxNameLength = 50

    var id: UUID
    var name: String
    var createdDate: Date
    var sortOrder: Int = 0

    var symbolName: String = "list.bullet.circle.fill"
    var coverImageData: Data?
    
    // Relationships
    @Relationship(inverse: \Book.lists)
    var books: [Book]?
    
    init(id: UUID = UUID(), name: String, symbolName: String = "list.bullet.circle.fill", createdDate: Date = Date()) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.createdDate = createdDate
    }
}
