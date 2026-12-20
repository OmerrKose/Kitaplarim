//
//  BookDetailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

// MARK: - Main View

struct BookDetailView: View {
    @Bindable var book: Book
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var activeSheet: BookDetailSheet? = nil
    @State private var isDescriptionExpanded = false
    @State private var bookToDelete: Book? = nil
    @State private var scrollOffset: CGFloat = 0
    @State private var blurredBackdropImage: UIImage? = nil

    private var navTitleProgress: CGFloat {
        BookDetailCollapseMath.navTitleProgress(for: scrollOffset)
    }

    var body: some View {
        ZStack(alignment: .top) {
            PaperBackground()

            // Softly blurred cover-color backdrop extending under nav bar
            BookDetailBackdropView(
                book: book,
                blurredCoverImage: blurredBackdropImage,
                scrollOffset: scrollOffset
            )
            .ignoresSafeArea(edges: .top)

            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // 1. Hero Cover, Title, Authors, Rating & Natural Metadata
                    BookDetailHeaderView(book: book)

                    // 2. High-Priority Unified Reading & Action Area (Card)
                    BookDetailStatusSection(
                        book: book,
                        onStartSession: {
                            BookProgressSyncHelper.beginReading(book)
                            activeSheet = .readingSession
                        },
                        onComplete: {
                            activeSheet = .celebration
                        }
                    )
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // 3. Description (Plain Section)
                    if let description = book.descriptionText, !description.isEmpty {
                        descriptionSection(text: description)
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                    }

                    // 4. Quotes (Plain Section)
                    BookDetailQuotesSection(
                        book: book,
                        onScanQuote: { activeSheet = .ocrScanner },
                        onShareQuote: { quote in activeSheet = .quoteShare(quote) }
                    )
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // 5. Personal Notes (Plain Section)
                    BookDetailNotesSection(book: book)
                        .padding(.horizontal, AppSpacing.screenHorizontal)

                    // 6. Lists Section (Compact, No Card)
                    BookDetailListsSection(book: book)
                        .padding(.horizontal, AppSpacing.screenHorizontal)

                    // 6.5. Loan Tracking Section (Compact Row)
                    BookDetailLoanSection(book: book, onLoan: {
                        activeSheet = .loanBook
                    })
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // 7. Book Metadata & Details (Plain Section)
                    BookDetailInfoSection(book: book)
                        .padding(.horizontal, AppSpacing.screenHorizontal)

                    // 8. Reading Sessions History (Plain Section)
                    if !book.safeSessions.isEmpty {
                        BookDetailSessionsSection(book: book)
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                    }

                    // 9. Danger Zone: Delete Book Button
                    deleteButton
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                        .padding(.top, AppSpacing.xs)

                    Spacer(minLength: AppSpacing.lg)
                }
                .padding(.bottom, AppSpacing.md)
            }
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                let raw = geometry.contentOffset.y + geometry.contentInsets.top
                let clamped = min(max(raw, -240), BookDetailCollapseMath.navTitleEndOffset + 40)
                return clamped.rounded()
            } action: { oldValue, newValue in
                if oldValue != newValue {
                    scrollOffset = newValue
                }
            }

            // Progressive background behind toolbar, under status bar
            BookDetailProgressiveNavBar(progress: navTitleProgress)
        }
        .scrollDismissesKeyboard(.interactively)
        .dismissKeyboardOnTap()
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .bookDetailToolbar(
            book: book,
            navTitleProgress: navTitleProgress,
            onEdit: { activeSheet = .edit },
            onShare: { activeSheet = .bookShare },
            onDelete: { bookToDelete = book }
        )
        .task(id: "\(book.coverImageData?.count ?? 0)_\(book.thumbnailURL?.absoluteString ?? "")") {
            guard let sourceImage = await BookCoverImageSource.image(for: book) else {
                blurredBackdropImage = nil
                return
            }
            let blurred = await Task.detached(priority: .userInitiated) {
                BookDetailBackdropView.makeBlurredBackdrop(from: sourceImage)
            }.value
            if !Task.isCancelled {
                blurredBackdropImage = blurred
            }
        }
        .bookDetailSheets(sheet: $activeSheet, book: book)
        .bookDeletionConfirmation(item: $bookToDelete) { target in
            deleteBook(target)
        }
        .logViewAppearance("BookDetailView")
    }

    // MARK: - Description Section
    private func descriptionSection(text: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Label("Kitap Özeti", systemImage: "text.book.closed.fill")
                    .font(AppTypography.bookTitle)
                    .foregroundStyle(AppColors.primaryText)
                Spacer()
            }

            Text(text)
                .font(.body)
                .lineSpacing(6)
                .foregroundStyle(AppColors.textPrimary.opacity(0.9))
                .lineLimit(isDescriptionExpanded ? nil : 5)

            if text.count > 180 {
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        isDescriptionExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(isDescriptionExpanded ? "Daha Az Göster" : "Devamını Oku")
                        Image(systemName: isDescriptionExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption2.weight(.bold))
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppColors.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppColors.primary.opacity(0.10))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
        .appCardStyle(cornerRadius: AppRadius.card)
        .appShadow(AppShadow.subtle)
    }

    // MARK: - Delete Action & UI
    private var deleteButton: some View {
        Button(role: .destructive) {
            bookToDelete = book
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "trash")
                Text("Kitaplıktan Sil")
            }
            .font(AppTypography.subheadline.weight(.semibold))
            .foregroundStyle(AppColors.destructive)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(AppColors.destructive.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func deleteBook(_ target: Book) {
        BookDeletionHelper.delete(book: target, context: modelContext)
        dismiss()
    }
}
