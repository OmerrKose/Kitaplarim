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
    var availableBackups: [LocalBackup] = []
    var restoreResultAlertText: String? = nil
    var pendingRestoreURL: URL? = nil
    var backupToDelete: URL? = nil
    var showDeleteAllAlert = false

    var lastBackupDateString: String {
        availableBackups.first?.modifiedAt.appFormattedMedium ?? "Henüz yedek yok"
    }

    func refreshState() {
        self.availableBackups = CloudBackupService.shared.listLocalBackups()
    }

    func triggerCreateBackup(container: ModelContainer) {
        isCreatingBackup = true
        Task {
            do {
                let backupURL = try await CloudBackupService.shared.createBackup(container: container)
                isCreatingBackup = false
                backupShareURL = backupURL
                refreshState()
                toast = ToastMessage(message: "Kütüphane yedeği başarıyla oluşturuldu!", type: .success)
                showShareSheet = true
            } catch {
                isCreatingBackup = false
                toast = ToastMessage(message: "Yedek oluşturulamadı. Cihaz depolama alanını kontrol edip tekrar dene.", type: .error)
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
            self.toast = ToastMessage(message: "Yedek dosyası silinemedi. Lütfen tekrar dene.", type: .error)
        }
    }

    func deleteAllBackups() {
        do {
            try CloudBackupService.shared.deleteAllBackups()
            refreshState()
            self.toast = ToastMessage(message: "Tüm yedekler silindi", type: .warning)
            HapticManager.notification(.warning)
        } catch {
            self.toast = ToastMessage(message: "Yedekler silinemedi. Lütfen tekrar dene.", type: .error)
        }
    }

    func handleFileImport(_ result: Result<[URL], Error>, container: ModelContainer) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            pendingRestoreURL = url
        case .failure:
            toast = ToastMessage(message: "Dosya açılamadı. Dosyalar uygulamasından geçerli bir .kitaplarim veya .json yedeği seçin.", type: .error)
        }
    }

    func restoreFromURL(_ url: URL, container: ModelContainer) {
        isRestoring = true
        Task {
            do {
                let result = try await CloudBackupService.shared.restoreBackup(from: url, container: container)
                isRestoring = false
                restoreResultAlertText = "\(result.booksAdded) yeni kitap ve \(result.listsAdded) liste kütüphanenize başarıyla eklendi."
            } catch {
                isRestoring = false
                toast = ToastMessage(message: "Yedek geri yüklenemedi. Dosyanın Kitaplarım yedeği olduğundan emin olup tekrar deneyin.", type: .error)
            }
        }
    }
}
