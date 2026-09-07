//
//  BookDetailStatusSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailStatusSection: View {
    @Bindable var book: Book

    var body: some View {
        Menu {
            ForEach(ReadingStatus.allCases) { status in
                Button {
                    withAnimation(.spring(response: 0.25)) {
                        book.status = status
                        if status == .read && book.finishedDate == nil {
                            book.finishedDate = Date()
                        } else if status != .read {
                            book.finishedDate = nil
                        }
                    }
                    HapticManager.selection()
                } label: {
                    HStack {
                        Label(status.rawValue, systemImage: status.icon)
                        if book.status == status {
                            Spacer()
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: book.status.icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(book.status.color)
                    .frame(width: 32, height: 32)
                    .background(book.status.color.opacity(0.12))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringKey("Status"))
                        .font(.caption)
                        .foregroundStyle(AppColors.secondaryText)
                    Text(book.status.localizedKey)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppColors.primaryText)
                }

                Spacer()

                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppColors.tertiaryText)
            }
            .padding(AppSpacing.cardPadding)
            .background(AppColors.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
            .appSubtleBorder(radius: AppRadius.large)
        }
        .buttonStyle(.plain)
    }
}
