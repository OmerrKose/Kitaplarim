//
//  CloudBackupHistorySection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct CloudBackupHistorySection: View {
    let availableBackups: [LocalBackup]
    let onRestore: (URL) -> Void
    let onDelete: (URL) -> Void
    let onDeleteAll: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text("Cihazdaki Son Yedekler")
                    .font(.headline)
                Spacer()
                Text("\(availableBackups.count) Yedek")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Tümünü Sil", role: .destructive) {
                    onDeleteAll()
                }
                .font(.caption.bold())
                .foregroundStyle(.red)
                .buttonStyle(.plain)
            }
            .padding(.bottom, 2)

            ForEach(availableBackups) { backup in
                let url = backup.url
                HStack {
                    Image(systemName: "doc.zipper")
                        .foregroundStyle(AppColors.primary)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(url.lastPathComponent)
                            .font(.caption.bold())
                            .lineLimit(1)
                        Text(backup.modifiedAt.appFormattedMedium)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()

                    // Restore Button
                    Button {
                        onRestore(url)
                    } label: {
                        Text("Yükle")
                            .font(.caption.bold())
                            .foregroundStyle(AppColors.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(AppColors.primary.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    // Delete Button
                    Button {
                        onDelete(url)
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(6)
                            .background(AppColors.destructive.opacity(0.10))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
                Divider()
            }
        }
        .appCardStyle()
    }
}
