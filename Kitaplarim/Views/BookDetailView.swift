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
    @Query(sort: \LibraryList.name) private var allLists: [LibraryList]
    @Query private var allBooks: [Book]

    private enum ActiveSheet: Identifiable {
        case edit
        case ocrScanner
        case readingSession
        case bookShare
        case quoteShare(BookQuote)
        case celebration

        var id: String {
            switch self {
            case .edit: return "edit"
            case .ocrScanner: return "ocrScanner"
            case .readingSession: return "readingSession"
            case .bookShare: return "bookShare"
            case .quoteShare(let q): return "quote_\(q.id)"
            case .celebration: return "celebration"
            }
        }
    }

    @State private var activeSheet: ActiveSheet? = nil
    @State private var isDescriptionExpanded = false
    @State private var showDeleteConfirmation = false
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                // 1. Hero Cover, Title, Authors, Rating & Natural Metadata
                BookDetailHeaderView(book: book)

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

                // 6. Lists Section (Plain Section)
                listsSection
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
        .scrollDismissesKeyboard(.interactively)
        .dismissKeyboardOnTap()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    activeSheet = .bookShare
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }

                Button("Düzenle") {
                    activeSheet = .edit
                }

                Menu {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Kitaplıktan Sil", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .edit:
                BookFormView(book: book)
            case .ocrScanner:
                OCRScannerView(
                    bookTitle: book.title,
                    defaultPage: book.currentPage
                ) { newQuote in
                    withAnimation {
                        if book.quotes == nil { book.quotes = [] }
                        book.quotes?.append(newQuote)
                    }
                }
            case .readingSession:
                ReadingSessionSheet(book: book)
            case .bookShare:
                BookShareSheet(book: book)
            case .quoteShare(let quote):
                QuoteShareSheet(quote: quote, book: book)
            case .celebration:
                BookCompletionCelebrationSheet(book: book, onShare: {
                    activeSheet = .bookShare
                })
            }
        }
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
    // MARK: - Lists Section
    private var listsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Label(LocalizedStringKey("Lists"), systemImage: "list.bullet")
                .font(.headline)
                .foregroundStyle(AppColors.primaryText)

            if allLists.isEmpty {
                Text(LocalizedStringKey("No lists yet."))
                    .font(.caption)
                    .foregroundStyle(AppColors.secondaryText)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppSpacing.xs) {
                        ForEach(allLists) { list in
                            listToggle(for: list)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func listToggle(for list: LibraryList) -> some View {
        let isSelected = book.lists?.contains(list) ?? false
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                if isSelected {
                    book.lists?.removeAll(where: { $0.id == list.id })
                } else {
                    if book.lists == nil { book.lists = [] }
                    book.lists?.append(list)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                Text(list.name)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isSelected ? Color.white : AppColors.primaryText)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(isSelected ? AppColors.primary : AppColors.card)
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(isSelected ? Color.clear : AppColors.separator.opacity(0.35), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Description Section
    private func descriptionSection(text: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Label(LocalizedStringKey("Description"), systemImage: "text.alignleft")
                .font(.headline)
                .foregroundStyle(AppColors.primaryText)

            Text(text)
                .font(.subheadline)
                .lineSpacing(5)
                .foregroundStyle(AppColors.secondaryText)
                .lineLimit(isDescriptionExpanded ? nil : 4)

            if text.count > 200 {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isDescriptionExpanded.toggle()
                    }
                } label: {
                    Text(isDescriptionExpanded ? "Daha Az" : "Daha Fazla...")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppColors.accent)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
        let remainingBooks = allBooks.filter { $0.id != book.id }
        modelContext.delete(book)
        try? modelContext.save()
        WidgetDataSyncService.shared.syncImmediately(books: remainingBooks)
        Task {
            await LibrarySyncService.shared.sync(books: remainingBooks, context: modelContext)
        }
        dismiss()
    }
}

// MARK: - Book Completion Celebration Sheet
struct BookCompletionCelebrationSheet: View {
    @Bindable var book: Book
    let onShare: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var personalNotes: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // Celebration Badge
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(AppColors.success)

                        Text("Tebrikler!")
                            .font(AppTypography.title)
                            .foregroundStyle(AppColors.textPrimary)

                        Text("Bu kitabı başarıyla tamamladınız.")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .padding(.top, AppSpacing.md)

                    // Book Cover & Summary
                    HStack(spacing: 16) {
                        BookCoverView(book: book, width: 68, height: 102, cornerRadius: AppRadius.medium)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(book.title)
                                .font(AppTypography.headline)
                                .foregroundStyle(AppColors.textPrimary)
                                .lineLimit(2)

                            if let author = book.authors.first {
                                Text(author)
                                    .font(AppTypography.subheadline)
                                    .foregroundStyle(AppColors.textSecondary)
                                    .lineLimit(1)
                            }

                            if let pages = book.pageCount {
                                Text("\(pages) sayfa okundu")
                                    .font(AppTypography.captionSmall)
                                    .foregroundStyle(AppColors.textTertiary)
                                    .padding(.top, 2)
                            }
                        }
                        Spacer()
                    }
                    .padding(AppSpacing.cardPadding)
                    .background(AppColors.card)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.large)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // Rating Section
                    VStack(spacing: 8) {
                        Text("Bu kitaba puanınız:")
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(AppColors.textPrimary)

                        StarRatingView(rating: Binding(
                            get: { book.rating ?? 0 },
                            set: { book.rating = $0 }
                        ))
                    }
                    .padding(AppSpacing.cardPadding)
                    .frame(maxWidth: .infinity)
                    .background(AppColors.card)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.large)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // Notes Section
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Kapanış Düşüncesi / Notunuz:")
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(AppColors.textPrimary)

                        TextField("Kitap hakkında ne düşünüyorsunuz?", text: $personalNotes, axis: .vertical)
                            .lineLimit(3...5)
                            .padding(10)
                            .background(AppColors.secondarySurface)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    }
                    .padding(AppSpacing.cardPadding)
                    .background(AppColors.card)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.large)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // Action Buttons
                    VStack(spacing: 10) {
                        Button {
                            saveNotes()
                            dismiss()
                            Task { @MainActor in
                                try? await Task.sleep(for: .milliseconds(350))
                                onShare()
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles.rectangle.stack")
                                Text("Bitirdim Kartı Paylaş")
                            }
                            .font(AppTypography.subheadlineBold)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(AppColors.secondarySurface)
                            .foregroundStyle(AppColors.primary)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            saveNotes()
                            dismiss()
                        } label: {
                            Text("Kitaplığıma Kaydet")
                                .font(AppTypography.headline)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(AppColors.primary)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .padding(.top, AppSpacing.xs)

                    Spacer(minLength: 20)
                }
            }
            .background(AppColors.background)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kapat") {
                        saveNotes()
                        dismiss()
                    }
                }
            }
            .onAppear {
                personalNotes = book.personalNotes ?? ""
                HapticManager.notification(.success)
            }
        }
    }

    private func saveNotes() {
        let trimmed = personalNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            book.personalNotes = trimmed
        }
    }
}
