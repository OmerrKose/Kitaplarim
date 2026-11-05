//
//  CurrentlyReadingHeroView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import SwiftData

struct CurrentlyReadingHeroView: View {
    let readingBooks: [Book]
    let onSelectBook: (Book) -> Void
    let onStartSession: (Book) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Şu An Okunanlar", count: readingBooks.count)
                .padding(.horizontal, 20)

            if readingBooks.count == 1, let singleBook = readingBooks.first {
                CurrentlyReadingCardView(
                    book: singleBook,
                    isCarousel: false,
                    onSelect: { onSelectBook(singleBook) },
                    onStartSession: { onStartSession(singleBook) }
                )
                .padding(.horizontal, 16)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(readingBooks) { book in
                            CurrentlyReadingCardView(
                                book: book,
                                isCarousel: true,
                                onSelect: { onSelectBook(book) },
                                onStartSession: { onStartSession(book) }
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }
}

private struct CardPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct CurrentlyReadingCardView: View {
    @Bindable var book: Book
    let isCarousel: Bool
    let onSelect: () -> Void
    let onStartSession: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var dailyLogs: [DailyReadingLog]

    private var paceEstimate: ReadingPaceEstimate? {
        ReadingPaceEstimator.estimate(book: book, dailyLogs: dailyLogs)
    }

    var body: some View {
        let total = book.pageCount ?? 0
        let current = book.currentPage ?? 0
        let isNotStarted = current == 0 || total == 0
        let actionColor = AppColors.primaryFill
        VStack(spacing: 0) {
            // Tappable upper area for opening book detail (covers entire top half of card)
            Button {
                onSelect()
            } label: {
                HStack(spacing: 14) {
                    BookCoverView(book: book, width: 64, height: 96, cornerRadius: 2)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(book.title)
                            .font(AppTypography.bookTitle)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        if let author = book.authors.first {
                            Text(author)
                                .font(AppTypography.bookAuthor)
                                .foregroundStyle(AppColors.textSecondary)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 4)

                        // Bookmark Progress Bar
                        let ratio = total > 0 ? min(max(Double(current) / Double(total), 0.0), 1.0) : 0.0
                        let percent = Int(ratio * 100)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                BookmarkProgressBar(progress: ratio)
                                Text("%\(percent)")
                                    .font(AppTypography.captionBold)
                                    .foregroundStyle(AppColors.primary)
                            }
                            if total > 0 {
                                Text("\(current) / \(total) sayfa")
                                    .font(AppTypography.captionSmall)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Okuma ilerlemesi")
                        .accessibilityValue("%\(percent), \(current) / \(total) sayfa")

                        if let estimate = paceEstimate {
                            HStack(spacing: 4) {
                                Image(systemName: "calendar.badge.clock")
                                    .font(.system(size: 10, weight: .semibold))
                                Text(estimate.heroCardText)
                                    .font(AppTypography.captionSmall.bold())
                            }
                            .foregroundStyle(AppColors.primary)
                            .padding(.top, 1)
                            .accessibilityLabel("Tahmini bitiş \(estimate.heroCardText)")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .padding(.top, 14)
                .padding(.bottom, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(CardPressButtonStyle())

            Divider()
                .opacity(0.6)
                .padding(.horizontal, 14)

            // Primary & Secondary Reading Actions
            HStack(spacing: 10) {
                // Primary Action: Start / Continue Reading Session
                Button {
                    onStartSession()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isNotStarted ? "play.fill" : "timer")
                            .font(AppTypography.captionBold)
                        Text(isNotStarted ? "Okumaya Başla" : "Okumaya Devam Et")
                            .font(AppTypography.subheadlineBold)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 44)
                    .background(actionColor)
                    .foregroundStyle(AppColors.onPrimaryFill)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                // Secondary Action: Quick +10 pages
                Button {
                    let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.springSnappy
                    withAnimation(animation) {
                        WidgetDataSyncService.shared.clearPendingPage(for: book.id)
                        book.incrementProgress(by: 10)
                        try? modelContext.save()
                    }
                    #if canImport(ActivityKit)
                    if #available(iOS 16.1, *) {
                        ReadingLiveActivityService.shared.syncCurrentPageIfMatching(bookId: book.id, currentPage: book.currentPage ?? 0)
                    }
                    #endif
                    HapticManager.impact(.light)
                } label: {
                    HStack(spacing: 2) {
                        Image(systemName: "plus")
                            .font(AppTypography.captionSmall.bold())
                        Text("10 sf")
                            .font(AppTypography.captionBold)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(AppColors.secondarySurface)
                    .foregroundStyle(AppColors.textSecondary)
                    .clipShape(Capsule())
                    .appCapsuleBorder()
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 14)
        }
        .frame(width: isCarousel ? 320 : nil)
        .frame(maxWidth: isCarousel ? nil : .infinity)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .appSubtleBorder(radius: AppRadius.card)
        .appShadow(AppShadow.subtle)
    }
}
