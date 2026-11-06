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
    @State private var showDeleteConfirmation = false
    @State private var scrollOffset: CGFloat = 0
    @State private var decodedCoverImage: UIImage? = nil

    private var navTitleProgress: CGFloat {
        BookDetailCollapseMath.navTitleProgress(for: scrollOffset)
    }

    var body: some View {
        ZStack(alignment: .top) {
            PaperBackground()

            // Softly blurred cover-color backdrop extending under nav bar
            BookDetailBackdropView(
                book: book,
                decodedCoverImage: decodedCoverImage,
                scrollOffset: scrollOffset
            )
            .ignoresSafeArea(edges: .top)

            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // 1. Hero Cover, Title, Authors, Rating & Natural Metadata
                    BookDetailHeaderView(book: book, scrollOffset: scrollOffset)

                    // 2. High-Priority Unified Reading & Action Area (Card)
                    BookDetailStatusSection(
                        book: book,
                        onStartSession: {
                            if book.status != .reading {
                                book.status = .reading
                            }
                            book.lastReadDate = Date()
                            WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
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
                geometry.contentOffset.y + geometry.contentInsets.top
            } action: { _, newValue in
                scrollOffset = newValue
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
            onDelete: { showDeleteConfirmation = true }
        )
        .task(id: book.coverImageData) {
            if let data = book.coverImageData, let uiImage = UIImage(data: data), uiImage.isValidCoverImage {
                decodedCoverImage = uiImage
            } else {
                decodedCoverImage = nil
            }
        }
        .bookDetailSheets(sheet: $activeSheet, book: book)
        .onChange(of: book.status) { oldStatus, newStatus in
            if newStatus == .read && oldStatus != .read {
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(300))
                    activeSheet = .celebration
                }
            }
        }
        .confirmationDialog(
            "Bu kitabı kütüphanenizden silmek istediğinize emin misiniz?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Kitabı Sil", role: .destructive) {
                deleteBook()
            }
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text("\"\(book.title)\" kalıcı olarak silinecek. Bu işlem geri alınamaz.")
        }
        .logViewAppearance("BookDetailView")
    }

    // MARK: - Description Section
    private func descriptionSection(text: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Label("Kitap Özeti", systemImage: "text.book.closed.fill")
                    .font(.system(.headline, design: .serif).weight(.bold))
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
                            .font(.system(size: 10, weight: .bold))
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppColors.primary)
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
            showDeleteConfirmation = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "trash")
                Text("Kitaplığımdan Sil")
            }
            .font(AppTypography.subheadline.weight(.semibold))
            .foregroundStyle(AppColors.destructive)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(AppColors.destructive.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func deleteBook() {
        HapticManager.notification(.warning)
        LibrarySyncService.shared.recordDeletion(bookId: book.id)
        modelContext.delete(book)
        try? modelContext.save()
        WidgetDataSyncService.shared.syncImmediately(context: modelContext)
        Task {
            await LibrarySyncService.shared.sync(context: modelContext)
        }
        dismiss()
    }
}
