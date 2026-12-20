//
//  SettingsDataPurgeSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI
import SwiftData

struct SettingsDataPurgeSection: View {
    @Binding var toast: ToastMessage?
    @Environment(\.modelContext) private var modelContext
    @State private var showingDeleteAlert = false

    var body: some View {
        Button(role: .destructive) {
            showingDeleteAlert = true
        } label: {
            HStack {
                Image(systemName: "trash.fill")
                    .foregroundStyle(.red)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tüm Kitapları Sil")
                        .fontWeight(.medium)
                        .foregroundStyle(.red)
                    Text("Kütüphanedeki tüm kitap ve alıntı verilerini sıfırlar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
        .destructiveConfirmation(
            isPresented: $showingDeleteAlert,
            title: "Tüm Kitaplar Silinsin mi?",
            message: "Tüm kütüphanenizi silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.",
            confirmTitle: "Sil"
        ) {
            deleteAllBooks()
        }
    }

    /// Deletes every book, records each deletion for sync, and reports the result via toast.
    private func deleteAllBooks() {
        do {
            let fetchedBooks = try modelContext.fetch(FetchDescriptor<Book>())
            for book in fetchedBooks {
                LibrarySyncService.shared.recordDeletion(bookId: book.id)
                modelContext.delete(book)
            }
            try modelContext.save()
            toast = ToastMessage(message: "Tüm kitaplar silindi", type: .warning)
        } catch {
            toast = ToastMessage(message: "Kitaplar silinemedi. Uygulamayı yeniden başlatıp tekrar deneyin.", type: .error)
        }
    }
}
