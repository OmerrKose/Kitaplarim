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
    @State private var showingDeleteServerAlert = false
    @State private var isDeletingServerData = false

    var body: some View {
        Button(role: .destructive) {
            showingDeleteServerAlert = true
        } label: {
            HStack {
                Image(systemName: "icloud.slash")
                    .foregroundStyle(.red)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sunucudaki Verilerimi Sil")
                        .fontWeight(.medium)
                        .foregroundStyle(.red)
                    Text("Sunucudaki eşitlenmiş kitap verilerini kalıcı olarak kaldırır")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isDeletingServerData {
                    ProgressView()
                }
            }
        }
        .disabled(isDeletingServerData)
        .destructiveConfirmation(
            isPresented: $showingDeleteServerAlert,
            title: "Sunucu Verileri Silinsin mi?",
            message: "Bu cihaza ait sunucudaki tüm eşitlenmiş veriler kalıcı olarak silinecek. Cihazdaki kitaplarınız etkilenmez.",
            confirmTitle: "Sunucudan Sil"
        ) {
            deleteServerData()
        }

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

    private func deleteServerData() {
        isDeletingServerData = true
        Task {
            do {
                let count = try await LibrarySyncService.shared.deleteServerData()
                isDeletingServerData = false
                toast = ToastMessage(
                    message: count > 0 ? "Sunucudaki \(count) kayıt kalıcı olarak silindi." : "Sunucuda silinecek kayıt bulunamadı.",
                    type: .success
                )
            } catch {
                isDeletingServerData = false
                toast = ToastMessage(
                    message: "Sunucu verileri silinemedi. Bağlantını kontrol edip tekrar dene.",
                    type: .error
                )
            }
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
