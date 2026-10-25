//
//  BookDetailStatusPickerView.swift
//  Kitaplarim
//

import SwiftUI

struct BookDetailStatusPickerView: View {
    @Bindable var book: Book
    var onComplete: (() -> Void)? = nil

    private var totalPages: Int? { book.pageCount }
    private var current: Double { Double(book.currentPage ?? 0) }
    private var total: Double { Double(totalPages ?? 0) }
    private var hasTotal: Bool { total > 0 }
    private var progress: Double { hasTotal ? min(max(current / total, 0.0), 1.0) : 0.0 }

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
                            Image(systemName: "chevron.down")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                }
            }
            .buttonStyle(.plain)

            Spacer()

            if book.status == .reading && hasTotal {
                Text("%\(Int(progress * 100))")
                    .font(AppTypography.captionBold)
                    .foregroundStyle(Color.readingProgressColor(for: progress))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.readingProgressColor(for: progress).opacity(0.12))
                    .clipShape(Capsule())
            }
        }
    }
}
