//
//  CloudBackupHistorySection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct CloudBackupHistorySection: View {
    let availableBackups: [URL]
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

            ForEach(availableBackups, id: \.self) { url in
                HStack {
                    Image(systemName: "doc.zipper")
                        .foregroundStyle(.indigo)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(url.lastPathComponent)
                            .font(.caption.bold())
                            .lineLimit(1)
                        if let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate {
                            Text(date.appFormattedMedium)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()

                    // Restore Button
                    Button {
                        onRestore(url)
                    } label: {
                        Text("Yükle")
                            .font(.caption.bold())
                            .foregroundStyle(.indigo)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.indigo.opacity(0.12))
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
                            .background(Color.red.opacity(0.10))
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
