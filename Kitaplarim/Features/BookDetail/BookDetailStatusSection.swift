//
//  BookDetailStatusSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailStatusSection: View {
    @Bindable var book: Book
    var onStartSession: (() -> Void)? = nil
    var onComplete: (() -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            // ─── Status Header & Selector ─────────────────────────────────
            BookDetailStatusPickerView(book: book, onComplete: onComplete)

            // ─── Content based on Status ──────────────────────────────────
            switch book.status {
            case .reading:
                BookDetailActiveReadingView(
                    book: book,
                    onStartSession: onStartSession,
                    onComplete: onComplete
                )

            case .wantToRead:
                wantToReadContent

            case .read:
                readCompletedContent

            case .didNotFinish:
                didNotFinishContent
            }
        }
        .padding(AppSpacing.cardPadding)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .appSubtleBorder(radius: AppRadius.card)
        .appShadow(AppShadow.subtle)
    }

    // MARK: - Want To Read Content
    private var wantToReadContent: some View {
        Button {
            let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
            withAnimation(animation) {
                book.status = .reading
                book.lastReadDate = Date()
                book.updatedAt = Date()
            }
            WidgetDataSyncService.shared.clearPendingPage(for: book.id)
            WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
            HapticManager.notification(.success)
            onStartSession?()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "play.fill")
                    .font(AppTypography.subheadlineBold)
                Text("Okumaya Başla")
                    .font(AppTypography.headline)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(AppColors.primaryFill)
            .foregroundStyle(AppColors.onPrimaryFill)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Okuma seansı başlat")
        .padding(.top, 2)
    }

    // MARK: - Read Completed Content
    private var readCompletedContent: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.success)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Kitap Tamamlandı")
                        .font(AppTypography.subheadlineBold)
                        .foregroundStyle(AppColors.textPrimary)

                    if let finishDate = book.finishedDate {
                        Text("\(finishDate.appFormattedMedium) tarihinde bitirildi")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
                Spacer()
            }
            .padding(.top, 4)

            Button {
                let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
                withAnimation(animation) {
                    book.status = .reading
                    book.currentPage = 0
                    book.lastReadDate = Date()
                    book.updatedAt = Date()
                    book.finishedDate = nil
                }
                WidgetDataSyncService.shared.clearPendingPage(for: book.id)
                WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
                HapticManager.notification(.success)
                onStartSession?()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(AppTypography.subheadlineBold)
                    Text("Yeniden Oku")
                        .font(AppTypography.headline)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(AppColors.secondarySurface)
                .foregroundStyle(AppColors.textPrimary)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                .appSubtleBorder(radius: AppRadius.medium)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Kitabı baştan yeniden oku")
        }
    }

    // MARK: - Did Not Finish Content
    private var didNotFinishContent: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Bu kitap yarım bırakıldı.")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
                Spacer()
            }

            Button {
                let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
                withAnimation(animation) {
                    book.status = .reading
                    book.lastReadDate = Date()
                    book.updatedAt = Date()
                }
                WidgetDataSyncService.shared.clearPendingPage(for: book.id)
                WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
                HapticManager.notification(.success)
                onStartSession?()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "play.fill")
                        .font(AppTypography.subheadlineBold)
                    Text("Okumaya Devam Et")
                        .font(AppTypography.headline)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(AppColors.primaryFill)
                .foregroundStyle(AppColors.onPrimaryFill)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Yarım bırakılan kitabı okumaya devam et")
        }
    }
}
