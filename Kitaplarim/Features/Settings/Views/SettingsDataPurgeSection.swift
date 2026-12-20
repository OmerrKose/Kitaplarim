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
    @State private var isDeleting = false
    @State private var pendingBookCount = 0
    @State private var pendingListCount = 0

    private var confirmationMessage: String {
        "Bu cihazdaki ve sunucudaki \(pendingBookCount) kitap, \(pendingListCount) liste ve tüm okuma kayıtların kalıcı olarak silinecek. Belgelerin ve yedek dosyaların silinmez. Bu işlem geri alınamaz."
    }

    var body: some View {
        Button(role: .destructive) {
            pendingBookCount = (try? modelContext.fetchCount(FetchDescriptor<Book>())) ?? 0
            pendingListCount = (try? modelContext.fetchCount(FetchDescriptor<LibraryList>())) ?? 0
            showingDeleteAlert = true
        } label: {
            HStack {
                Image(systemName: "trash.fill")
                    .foregroundStyle(.red)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tüm Verilerimi Sil")
                        .fontWeight(.medium)
                        .foregroundStyle(.red)
                    Text("Bu cihazdaki ve sunucudaki kitap, liste ve okuma kayıtlarını kalıcı olarak siler")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isDeleting {
                    ProgressView()
                }
            }
        }
        .disabled(isDeleting)
        .destructiveConfirmation(
            isPresented: $showingDeleteAlert,
            title: "Tüm Verilerin Silinsin mi?",
            message: confirmationMessage,
            confirmTitle: "Tümünü Sil"
        ) {
            deleteAllData()
        }
    }

    private func deleteAllData() {
        isDeleting = true
        Task {
            do {
                _ = try await LibrarySyncService.shared.deleteAllData(context: modelContext)
                isDeleting = false
                toast = ToastMessage(
                    message: "Tüm verilerin kalıcı olarak silindi.",
                    type: .success
                )
            } catch LibrarySyncService.DeleteAllDataError.localPurgeFailed {
                isDeleting = false
                toast = ToastMessage(
                    message: "Sunucudaki verilerin silindi ama cihazdaki silinemedi. Tekrar dene.",
                    type: .error
                )
            } catch {
                isDeleting = false
                toast = ToastMessage(
                    message: "Sunucuya ulaşılamadı, hiçbir veri silinmedi. Bağlantı gelince tekrar dene.",
                    type: .error
                )
            }
        }
    }
}
