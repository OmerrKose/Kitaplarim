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
    @Query(sort: \LibraryList.name) private var allLists: [LibraryList]

    @State private var showEditSheet = false
    @State private var showOCRScanner = false
    @State private var showReadingSession = false
    @State private var showBookShareSheet = false
    @State private var selectedQuoteForShare: BookQuote? = nil
    @State private var isDescriptionExpanded = false

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                // 1. Hero Cover, Title, Authors, Rating & Metadata
                BookDetailHeaderView(book: book)

                // 2. Reading Status Selector (Card with Native Menu)
                BookDetailStatusSection(book: book)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                // 3. Reading Progress (Active while reading)
                if book.status == .reading {
                    BookDetailProgressSection(book: book) {
                        showReadingSession = true
                    }
                    .appCardStyle()
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                }

                // 4. Lists Section
                listsSection
                    .appCardStyle()
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                // 5. Description Section
                if let description = book.descriptionText, !description.isEmpty {
                    descriptionSection(text: description)
                        .appCardStyle()
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                }

                // 6. Quotes Section
                BookDetailQuotesSection(
                    book: book,
                    onScanQuote: { showOCRScanner = true },
                    onShareQuote: { quote in selectedQuoteForShare = quote }
                )
                .appCardStyle()
                .padding(.horizontal, AppSpacing.screenHorizontal)

                // 7. Personal Notes Section
                BookDetailNotesSection(book: book)
                    .appCardStyle()
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                // 8. Book Metadata / Details Section
                BookDetailInfoSection(book: book)
                    .appCardStyle()
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                // 9. Reading Sessions History
                if !book.safeSessions.isEmpty {
                    BookDetailSessionsSection(book: book)
                        .appCardStyle()
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                }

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
                    showBookShareSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }

                Button("Düzenle") {
                    showEditSheet = true
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            BookFormView(book: book)
        }
        .sheet(isPresented: $showOCRScanner) {
            OCRScannerView(
                bookTitle: book.title,
                defaultPage: book.currentPage
            ) { newQuote in
                withAnimation {
                    if book.quotes == nil { book.quotes = [] }
                    book.quotes?.append(newQuote)
                }
            }
        }
        .sheet(isPresented: $showReadingSession) {
            ReadingSessionSheet(book: book)
        }
        .sheet(isPresented: $showBookShareSheet) {
            BookShareSheet(book: book)
        }
        .sheet(item: $selectedQuoteForShare) { quote in
            QuoteShareSheet(quote: quote, book: book)
        }
        .background(AppColors.groupedBackground)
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
            .background(isSelected ? AppColors.accent : Color(.secondarySystemGroupedBackground))
            .clipShape(Capsule())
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
}
