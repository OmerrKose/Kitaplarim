//
//  BookDetailActiveReadingView.swift
//  Kitaplarim
//

import SwiftUI

struct BookDetailActiveReadingView: View {
    @Bindable var book: Book
    var onStartSession: (() -> Void)? = nil
    var onComplete: (() -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 14) {
            BookDetailProgressInputView(book: book, onComplete: onComplete)

            // Primary CTA: Start / Continue Reading Session & Quick Finish Button
            HStack(spacing: 10) {
                if let onStartSession {
                    let isNotStarted = (book.currentPage ?? 0) == 0 || (book.pageCount ?? 0) == 0
                    Button {
                        onStartSession()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: isNotStarted ? "play.fill" : "timer")
                                .font(AppTypography.subheadlineBold)
                            Text(isNotStarted ? "Okumaya Başla" : "Okumaya Devam Et")
                                .font(AppTypography.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(AppColors.primary)
                        .foregroundStyle(AppColors.onPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
                    withAnimation(animation) {
                        book.status = .read
                        book.updatedAt = Date()
                        if let total = book.pageCount, total > 0 {
                            book.currentPage = total
                        }
                        if book.finishedDate == nil {
                            book.finishedDate = Date()
                        }
                    }
                    HapticManager.notification(.success)
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(350))
                        onComplete?()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(AppTypography.subheadlineBold)
                        Text("Bitir")
                            .font(AppTypography.subheadlineBold)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 46)
                    .background(AppColors.secondarySurface)
                    .foregroundStyle(AppColors.success)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.medium)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
