//
//  CloudSyncStatusHeaderCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct CloudSyncStatusHeaderCard: View {
    let bookCount: Int
    let listCount: Int
    let lastBackupDateString: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.12))
                    .frame(width: 48, height: 48)
                Image(systemName: "externaldrive.fill")
                    .font(.title3.bold())
                    .foregroundStyle(AppColors.primary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Kütüphane Verisi")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text("\(bookCount) Kitap • \(listCount) Liste")
                    .font(.caption.bold())
                    .foregroundStyle(.primary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("Son Yedek")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(lastBackupDateString)
                    .font(.caption.bold())
                    .foregroundStyle(AppColors.primary)
            }
        }
        .appCardStyle()
    }
}
