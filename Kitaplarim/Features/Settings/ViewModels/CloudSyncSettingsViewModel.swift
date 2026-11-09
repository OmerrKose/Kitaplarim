//
//  CloudSyncSettingsViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class CloudSyncSettingsViewModel {
    var isCreatingBackup = false
    var isRestoring = false
    var showingFileImporter = false
    var toast: ToastMessage? = nil

    var backupShareURL: URL? = nil
    var showShareSheet = false
    var availableBackups: [URL] = []
    var restoreResultAlertText: String? = nil
    var backupToDelete: URL? = nil
    var showDeleteAllAlert = false

    var lastBackupDateString: String {
        guard let newestURL = availableBackups.first,
              let date = (try? newestURL.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate else {
            return "Henüz yedek yok"
        }
        return date.appFormattedMedium
    }

    func refreshState() {
        self.availableBackups = CloudBackupService.shared.listLocalBackups()
    }

    func triggerCreateBackup(container: ModelContainer) {
        isCreatingBackup = true
        Task {
            do {
                let backupURL = try await CloudBackupService.shared.createBackup(container: container)
                await MainActor.run {
                    self.isCreatingBackup = false
                    self.backupShareURL = backupURL
                    refreshState()
                    self.toast = ToastMessage(message: "Kütüphane yedeği başarıyla oluşturuldu!", type: .success)
                    self.showShareSheet = true
                }
            } catch {
                await MainActor.run {
                    self.isCreatingBackup = false
                    self.toast = ToastMessage(message: "Yedek oluşturulamadı: \(error.localizedDescription)", type: .error)
                }
            }
        }
    }

    func deleteBackup(_ url: URL) {
        do {
            try CloudBackupService.shared.deleteBackup(at: url)
            refreshState()
            self.toast = ToastMessage(message: "Yedek dosyası silindi", type: .warning)
            HapticManager.notification(.warning)
        } catch {
            self.toast = ToastMessage(message: "Silinemedi: \(error.localizedDescription)", type: .error)
        }
    }

    func deleteAllBackups() {
        do {
            try CloudBackupService.shared.deleteAllBackups()
            refreshState()
            self.toast = ToastMessage(message: "Tüm yedekler silindi", type: .warning)
            HapticManager.notification(.warning)
        } catch {
            self.toast = ToastMessage(message: "Yedekler silinemedi: \(error.localizedDescription)", type: .error)
        }
    }

    func handleFileImport(_ result: Result<[URL], Error>, container: ModelContainer) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            restoreFromURL(url, container: container)
        case .failure(let error):
            toast = ToastMessage(message: "Dosya seçilemedi: \(error.localizedDescription)", type: .error)
        }
    }

    func restoreFromURL(_ url: URL, container: ModelContainer) {
        isRestoring = true
        Task {
            do {
                let result = try await CloudBackupService.shared.restoreBackup(from: url, container: container)
                await MainActor.run {
                    self.isRestoring = false
                    self.restoreResultAlertText = "\(result.booksAdded) yeni kitap ve \(result.listsAdded) liste kütüphanenize başarıyla eklendi."
                }
            } catch {
                await MainActor.run {
                    self.isRestoring = false
                    self.toast = ToastMessage(message: "Geri yükleme başarısız: \(error.localizedDescription)", type: .error)
                }
            }
        }
    }
}
