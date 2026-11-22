//
//  DocumentContextMenu.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import SwiftUI

struct DocumentContextMenu: View {
    let document: ReaderDocument
    var onRename: () -> Void
    var onDelete: () -> Void

    var body: some View {
        Button(action: onRename) {
            Label("Yeniden Adlandır", systemImage: "pencil")
        }

        if document.isFinished {
            Button {
                document.setFinished(false)
            } label: {
                Label("Okunmadı Olarak İşaretle", systemImage: "arrow.uturn.backward")
            }
        } else {
            Button {
                document.setFinished(true)
            } label: {
                Label("Bitti Olarak İşaretle", systemImage: "checkmark.circle")
            }
        }

        if document.progress > 0 || document.isFinished {
            Button {
                document.resetProgress()
            } label: {
                Label("İlerlemeyi Sıfırla", systemImage: "arrow.counterclockwise")
            }
        }

        ShareLink(item: document.fileURL) {
            Label("Paylaş", systemImage: "square.and.arrow.up")
        }

        Divider()

        Button(role: .destructive, action: onDelete) {
            Label("Sil", systemImage: "trash")
        }
    }
}
