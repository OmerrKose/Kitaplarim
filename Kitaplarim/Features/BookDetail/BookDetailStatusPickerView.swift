//
//  BookDetailStatusPickerView.swift
//  Kitaplarim
//

import SwiftUI

struct BookDetailStatusPickerView: View {
    @Bindable var book: Book
    var onComplete: (() -> Void)? = nil

    var body: some View {
        HStack {
            Menu {
                ForEach(ReadingStatus.allCases) { status in
                    Button {
                        let wasNotRead = book.status != .read
                        withAnimation(AppAnimation.statusChange) {
                            book.status = status
                            book.updatedAt = Date()
                            if status == .read && book.finishedDate == nil {
                                book.finishedDate = Date()
                            } else if status != .read {
                                book.finishedDate = nil
                            }
                        }
                        HapticManager.selection()
                        if status == .read && wasNotRead {
                            Task { @MainActor in
                                try? await Task.sleep(for: .milliseconds(350))
                                onComplete?()
                            }
                        }
                    } label: {
                        Label(status.localizedKey, systemImage: book.status == status ? "checkmark" : status.icon)
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: book.status.icon)
                        .font(AppTypography.captionBold)
                        .foregroundStyle(book.status.color)
                        .frame(width: 28, height: 28)
                        .background(book.status.color.opacity(0.12))
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 1) {
                        Text(LocalizedStringKey("Status"))
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                        HStack(spacing: 4) {
                            Text(book.status.localizedKey)
                                .font(AppTypography.subheadlineBold)
                                .foregroundStyle(AppColors.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Image(systemName: "chevron.down")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Durum seç: \(book.status.localizedTitle)")
            .accessibilityHint("Kitabın okuma durumunu değiştirmek için dokunun")

            Spacer()
        }
    }
}
