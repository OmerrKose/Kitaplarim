//
//  SettingsSyncHealthSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI
import SwiftData

struct SettingsSyncHealthSection: View {
    @AppStorage("backend_host") private var backendHost: String = "192.168.1.200"
    @Binding var isManualSyncing: Bool
    @Binding var toast: ToastMessage?
    @Environment(\.modelContext) private var modelContext

    @State private var syncService = LibrarySyncService.shared

    var body: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: "server.rack")
                    .foregroundStyle(AppColors.primary)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sunucu Adresi (IP)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    TextField("192.168.1.200", text: $backendHost)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.numbersAndPunctuation)
                }
            }

            HStack(spacing: 12) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .foregroundStyle(AppColors.primary)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Senkronizasyon")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text(syncService.status.displayText)
                        .font(.caption)
                        .foregroundStyle(syncService.isOnline ? AppColors.textSecondary : AppColors.warning)
                }
                Spacer()
                if syncService.status == .syncing || isManualSyncing {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button("Şimdi Eşitle") {
                        performManualSync()
                    }
                    .font(.caption.bold())
                    .buttonStyle(.bordered)
                    .tint(AppColors.primary)
                    .disabled(!syncService.isOnline || isManualSyncing)
                }
            }

            NavigationLink(destination: DiagnosticsListView()) {
                HStack(spacing: 12) {
                    Image(systemName: "waveform.path.ecg")
                        .foregroundStyle(AppColors.primary)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tanılama Raporları")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text("MetricKit çökme ve performans kayıtları")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text("Geliştirici Araçları")
            Text("Bu bölüm yalnızca geliştirici modunda görünür; son kullanıcılara gösterilmez.")
        }
    }

    /// Syncs all books with the backend and shows the resulting status as a toast.
    private func performManualSync() {
        guard !isManualSyncing else { return }
        isManualSyncing = true
        Task { @MainActor in
            defer {
                isManualSyncing = false
            }
            do {
                let fetchedBooks = try modelContext.fetch(FetchDescriptor<Book>())
                await syncService.sync(books: fetchedBooks, context: modelContext)
                switch syncService.status {
                case .synced:
                    toast = ToastMessage(message: "Katalog ile senkronize edildi", type: .success)
                case .error(let msg):
                    toast = ToastMessage(message: "Senkronizasyon hatası: \(msg)", type: .error)
                case .offline:
                    toast = ToastMessage(message: "İnternet bağlantısı yok", type: .warning)
                default:
                    break
                }
            } catch {
                toast = ToastMessage(message: "Kitaplar okunamadı: \(error.localizedDescription)", type: .error)
            }
        }
    }
}
