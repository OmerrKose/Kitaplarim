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
    var isSheet: Bool = false
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPresented) private var isPresented
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \LibraryList.name) private var allLists: [LibraryList]

    private enum ActiveSheet: Identifiable {
        case edit
        case ocrScanner
        case readingSession
        case bookShare
        case quoteShare(BookQuote)
        case celebration
        case loanBook

        var id: String {
            switch self {
            case .edit: return "edit"
            case .ocrScanner: return "ocrScanner"
            case .readingSession: return "readingSession"
            case .bookShare: return "bookShare"
            case .quoteShare(let q): return "quote_\(q.id)"
            case .celebration: return "celebration"
            case .loanBook: return "loanBook"
            }
        }
    }

    @State private var activeSheet: ActiveSheet? = nil
    @State private var isDescriptionExpanded = false
    @State private var showDeleteConfirmation = false
    @State private var scrollOffset: CGFloat = 0
    @State private var decodedCoverImage: UIImage? = nil
    @State private var showNewListAlert = false
    @State private var newListName = ""

    private var showsCloseButton: Bool {
        isSheet || isPresented
    }

    private var navTitleProgress: CGFloat {
        let startOffset: CGFloat = 140.0
        let endOffset: CGFloat = 180.0
        if scrollOffset <= startOffset { return 0.0 }
        if scrollOffset >= endOffset { return 1.0 }
        return (scrollOffset - startOffset) / (endOffset - startOffset)
    }

    private var progressiveNavBarBackground: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 44)
        }
        .frame(maxWidth: .infinity)
        .background {
            ZStack {
                Rectangle()
                    .fill(.ultraThinMaterial)
                AppColors.background
                    .opacity(0.85)
            }
            .ignoresSafeArea(edges: .top)
        }
        .opacity(navTitleProgress)
        .allowsHitTesting(false)
    }

    private var containingLists: [LibraryList] {
        (book.lists ?? []).sorted(by: { $0.name.localizedCompare($1.name) == .orderedAscending })
    }

    private func coverColor(for book: Book) -> Color {
        let palette: [Color] = [
            Color(red: 0.18, green: 0.24, blue: 0.38), // Deep Indigo
            Color(red: 0.54, green: 0.26, blue: 0.22), // Terracotta
            Color(red: 0.26, green: 0.38, blue: 0.32), // Muted Sage
            Color(red: 0.20, green: 0.32, blue: 0.42), // Slate Teal
            Color(red: 0.44, green: 0.28, blue: 0.22), // Warm Ochre
            Color(red: 0.42, green: 0.24, blue: 0.36), // Dusty Plum
            Color(red: 0.18, green: 0.32, blue: 0.26), // Forest
            Color(red: 0.25, green: 0.25, blue: 0.30)  // Mineral Charcoal
        ]
        let text = book.title
        guard !text.isEmpty else { return palette[0] }
        let code = text.utf8.reduce(0) { ($0 &* 31) &+ Int($1) }
        let index = (code % palette.count + palette.count) % palette.count
        return palette[index]
    }

    private var backdropView: some View {
        let baseHeight: CGFloat = 420
        let overscroll = max(0, -scrollOffset)
        let backdropHeight = baseHeight + overscroll
        let backdropOffsetY = scrollOffset > 0 ? -scrollOffset : 0
        let backdropOpacity = max(0.0, 1.0 - (max(0, scrollOffset) / 180.0))

        return ZStack {
            coverColor(for: book)
                .opacity(0.35)

            if let decodedCoverImage {
                Image(uiImage: decodedCoverImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: backdropHeight)
                    .blur(radius: 46)
                    .opacity(0.40)
            }

            LinearGradient(
                colors: [Color.black.opacity(0.20), Color.clear],
                startPoint: .top,
                endPoint: .center
            )
        }
        .frame(height: backdropHeight)
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0.0),
                    .init(color: .black, location: 0.35),
                    .init(color: .black.opacity(0.65), location: 0.65),
                    .init(color: .clear, location: 0.96),
                    .init(color: .clear, location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .offset(y: backdropOffsetY)
        .opacity(backdropOpacity)
        .allowsHitTesting(false)
    }

    var body: some View {
        ZStack(alignment: .top) {
            AppColors.background.ignoresSafeArea()

            // Softly blurred cover-color backdrop extending under nav bar
            backdropView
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
                    listsSection
                        .padding(.horizontal, AppSpacing.screenHorizontal)

                    // 6.5. Loan Tracking Section (Compact Row)
                    loanSection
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
            progressiveNavBarBackground
        }
        .scrollDismissesKeyboard(.interactively)
        .dismissKeyboardOnTap()
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            if showsCloseButton {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppColors.primaryText)
                            .frame(width: 32, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Kapat")
                }
            }
            ToolbarItem(placement: .principal) {
                if navTitleProgress > 0 {
                    HStack(spacing: 8) {
                        BookCoverView(
                            book: book,
                            width: 26,
                            height: 38,
                            cornerRadius: 4,
                            shadowRadius: 2,
                            shadowY: 1
                        )

                        Text(book.title)
                            .font(.headline)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .minimumScaleFactor(0.85)
                            .foregroundStyle(AppColors.primaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(navTitleProgress)
                    .scaleEffect(reduceMotion ? 1.0 : (0.85 + 0.15 * navTitleProgress))
                    .offset(y: reduceMotion ? 0 : ((1.0 - navTitleProgress) * 6))
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 4) {
                    Button {
                        activeSheet = .edit
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(AppColors.primaryText)
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Düzenle")

                    Menu {
                        Button {
                            activeSheet = .bookShare
                        } label: {
                            Label("Paylaş", systemImage: "square.and.arrow.up")
                        }

                        Button(role: .destructive) {
                            showDeleteConfirmation = true
                        } label: {
                            Label("Kitaplıktan Sil", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(AppColors.primaryText)
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Daha fazla işlem")
                }
            }
        }
        .task(id: book.coverImageData) {
            if let data = book.coverImageData {
                decodedCoverImage = UIImage(data: data)
            } else {
                decodedCoverImage = nil
            }
        }
        .alert("Yeni Liste Oluştur", isPresented: $showNewListAlert) {
            TextField("Liste Adı", text: $newListName)
            Button("İptal", role: .cancel) { newListName = "" }
            Button("Ekle") {
                let trimmed = newListName.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { return }
                let newList = LibraryList(name: trimmed)
                modelContext.insert(newList)
                toggleList(newList)
                newListName = ""
            }
            .disabled(newListName.trimmingCharacters(in: .whitespaces).isEmpty)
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
                        book.updatedAt = Date()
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
            case .loanBook:
                LoanBookSheet(book: book)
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
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Listelerde")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(AppColors.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)

            if containingLists.isEmpty {
                HStack(spacing: AppSpacing.sm) {
                    addToListChip

                    Text("Henüz bir listeye eklenmedi.")
                        .font(.subheadline)
                        .foregroundStyle(AppColors.secondaryText)
                }
                .padding(.vertical, 2)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(containingLists) { list in
                            NavigationLink(destination: ListDetailView(list: list)) {
                                HStack(spacing: 6) {
                                    let listColor = list.hexColor.flatMap { Color(hex: $0) } ?? AppColors.primary
                                    Image(systemName: list.symbolName)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(listColor)
                                    Text(list.name)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AppColors.primaryText)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(AppColors.card)
                                .clipShape(Capsule())
                                .appCapsuleBorder(color: AppColors.border.opacity(0.7))
                                .appShadow(AppShadow.subtle)
                            }
                            .buttonStyle(.plain)
                        }

                        addToListChip
                    }
                    .padding(.vertical, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var addToListChip: some View {
        Menu {
            if allLists.isEmpty {
                Button {
                    showNewListAlert = true
                } label: {
                    Label("Yeni Liste Oluştur...", systemImage: "plus")
                }
            } else {
                ForEach(allLists) { list in
                    let isInList = book.lists?.contains(where: { $0.id == list.id }) ?? false
                    Button {
                        toggleList(list)
                    } label: {
                        Label(list.name, systemImage: isInList ? "checkmark" : list.symbolName)
                    }
                }

                Divider()

                Button {
                    showNewListAlert = true
                } label: {
                    Label("Yeni Liste Oluştur...", systemImage: "plus")
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .bold))
                Text("Listeye Ekle")
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(AppColors.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(AppColors.primary.opacity(0.12))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(AppColors.primary.opacity(0.25), lineWidth: 1)
            )
        }
    }

    private func toggleList(_ list: LibraryList) {
        ListMembership.toggle(book: book, in: list, in: modelContext)
    }

    // MARK: - Loan Section
    private var loanSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Ödünç")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(AppColors.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(alignment: .center, spacing: AppSpacing.sm) {
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                        .fill(book.isLoaned ? AppColors.warning.opacity(0.12) : AppColors.primary.opacity(0.10))
                        .frame(width: 32, height: 32)
                    Image(systemName: book.isLoaned ? "person.crop.circle.badge.clock" : "arrow.up.forward.square")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(book.isLoaned ? AppColors.warning : AppColors.primary)
                }

                if book.isLoaned {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(book.loanBorrowerDisplayText ?? "\(book.loanedTo ?? "")'de")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppColors.primaryText)
                                .lineLimit(1)

                            if book.isLoanOverdue {
                                Text("gecikti")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(AppColors.warning)
                                    .clipShape(Capsule())
                                    .fixedSize()
                            }
                        }

                        // Duration and due date share the second line so the first line never wraps.
                        let detailParts = [
                            book.daysLoanedText,
                            book.loanDueDate.map { "Son teslim: \($0.formatted(date: .abbreviated, time: .omitted))" }
                        ].compactMap { $0 }
                        if !detailParts.isEmpty {
                            Text(detailParts.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(book.isLoanOverdue ? AppColors.warning : AppColors.secondaryText)
                        }
                    }

                    Spacer()

                    Button {
                        HapticManager.notification(.success)
                        NotificationScheduler.cancelLoanReminder(bookId: book.id)
                        withAnimation(AppAnimation.springSnappy) {
                            book.returnFromLoan()
                        }
                    } label: {
                        Text("Geri Alındı")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppColors.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(AppColors.primaryLight)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Kitabı geri alındı olarak işaretle")
                } else {
                    Text("Kitaplığınızda")
                        .font(.subheadline)
                        .foregroundStyle(AppColors.secondaryText)

                    Spacer()

                    Button {
                        HapticManager.impact(.light)
                        activeSheet = .loanBook
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "hand.raised.fill")
                                .font(.caption.weight(.semibold))
                            Text("Ödünç Ver")
                                .font(.subheadline.weight(.medium))
                        }
                        .foregroundStyle(AppColors.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppColors.primaryLight)
                        .clipShape(Capsule())
                    }
                    .accessibilityLabel("Kitabı ödünç ver")
                }
            }
            .padding(.horizontal, AppSpacing.cardPadding)
            .padding(.vertical, 10)
            .background(AppColors.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
            .appSubtleBorder(radius: AppRadius.medium)
            .appShadow(AppShadow.subtle)
        }
    }
    // MARK: - Description Section
    private func descriptionSection(text: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Label("Kitap Özeti", systemImage: "text.book.closed.fill")
                    .font(.system(.headline, design: .rounded).weight(.bold))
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
        .appCardStyle(cornerRadius: AppRadius.large)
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
                            set: {
                                book.rating = $0
                                book.updatedAt = Date()
                            }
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
                            Text("Tamamla")
                                .font(AppTypography.headline)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(AppColors.primary)
                                .foregroundStyle(AppColors.onPrimary)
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
                    Button {
                        saveNotes()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 32, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .presentationDragIndicator(.visible)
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
            book.updatedAt = Date()
        }
    }
}
