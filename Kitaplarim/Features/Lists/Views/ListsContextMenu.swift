//
//  ListsContextMenu.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct ListsContextMenu: View {
    let list: LibraryList
    var onEdit: () -> Void
    var onAddBooks: () -> Void
    var onStartReorder: () -> Void
    var onDelete: () -> Void

    var body: some View {
        Button(action: onEdit) {
            Label("Düzenle", systemImage: "pencil")
        }
        Button(action: onAddBooks) {
            Label("Kitap Ekle", systemImage: "plus.rectangle.on.rectangle")
        }
        Button(action: onStartReorder) {
            Label("Sırala", systemImage: "arrow.up.arrow.down")
        }
        Divider()
        Button(role: .destructive, action: onDelete) {
            Label("Sil", systemImage: "trash")
        }
    }
}
