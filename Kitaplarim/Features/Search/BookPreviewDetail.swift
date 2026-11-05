//
//  BookPreviewDetail.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct BookPreviewDetail: View {
    let item: BookItem
    let onAdd: (ReadingStatus) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var existingBook: Book? = nil
    @State private var selectedStatus: ReadingStatus = .wantToRead

    private func checkExistingBook() {
        if let rawIsbn = item.isbn13?.trimmingCharacters(in: .whitespacesAndNewlines), !rawIsbn.isEmpty {
            var descriptor = FetchDescriptor<Book>(
                predicate: #Predicate<Book> { book in
                    book.isbn == rawIsbn
                }
            )
            descriptor.fetchLimit = 1
            if let match = try? modelContext.fetch(descriptor).first {
                existingBook = match
                return
            }
        }

        let targetTitle = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !targetTitle.isEmpty else {
            existingBook = nil
            return
        }

        var descriptor = FetchDescriptor<Book>(
            predicate: #Predicate<Book> { book in
                book.title == targetTitle
            }
        )
        descriptor.fetchLimit = 1
        if let match = try? modelContext.fetch(descriptor).first {
            existingBook = match
            return
        }

        existingBook = nil
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // MARK: - Hero Cover Art
                VStack(spacing: 16) {
                    BookCoverView(
                        item: item,
                        width: 140,
                        height: 210,
                        cornerRadius: 2,
                        shadowRadius: 12,
                        shadowY: 6,
                        statusRibbon: existingBook?.status
                    )

                    // Title & Authors
                    VStack(spacing: 6) {
                        Text(item.title)
                            .font(AppTypography.display)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.primary)
                            .padding(.horizontal)

                        if !item.authors.isEmpty {
                            Text(item.authors.joined(separator: ", "))
                                .font(AppTypography.bookAuthor)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    }
                }
                .padding(.top, 16)

                // MARK: - App Store Style Meta Stats Banner
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        Spacer(minLength: 4)
                        if let date = item.publishedDate {
                            MetaStatBox(title: "YAYIN", value: String(date.prefix(4)))
                        }
                        if let genre = item.genre {
                            MetaStatBox(title: "TÜR", value: genre)
                        }
                        if let pages = item.pageCount {
                            MetaStatBox(title: "SAYFA", value: "\(pages)")
                        }
                        if let publisher = item.publisher {
                            MetaStatBox(title: "YAYINEVİ", value: publisher)
                        }
                        if let isbn = item.isbn13 {
                            MetaStatBox(title: "ISBN", value: isbn)
                        }
                        Spacer(minLength: 4)
                    }
                }

                // MARK: - Add or Status Changer Action Button
                if let existing = existingBook {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppColors.success)
                            .font(.headline)
                        Text("Kütüphanenizde:")
                            .font(.subheadline)
                            .foregroundStyle(AppColors.secondaryText)
                        ReadingStatusBadge(status: existing.status)
                        Spacer()
                    }
                    .appCardStyle()
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                } else {
                    Menu {
                        ForEach(ReadingStatus.allCases) { status in
                            Button {
                                onAdd(status)
                                checkExistingBook()
                                dismiss()
                            } label: {
                                Label(status.localizedKey, systemImage: status.icon)
                            }
                        }
                    } label: {
                        HStack(spacing: AppSpacing.xs) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                            Text("Kütüphaneye Ekle")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.primaryFill)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                }

                // MARK: - Genre Chip
                if let genre = item.genre {
                    HStack {
                        Text(genre)
                            .font(.caption.bold())
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .foregroundStyle(AppColors.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(AppColors.accent.opacity(0.12))
                            .clipShape(Capsule())
                        Spacer()
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                }

                // MARK: - Description Area
                VStack(alignment: .leading, spacing: 10) {
                    Text("Kitap Özeti & Açıklama")
                        .font(.system(.headline, design: .serif).weight(.bold))
                        .foregroundStyle(AppColors.primaryText)

                    if let description = item.description, !description.isEmpty {
                        Text(description)
                            .font(.subheadline)
                            .foregroundStyle(AppColors.secondaryText)
                            .lineSpacing(5)
                    } else {
                        Text("Bu eser için çevrimiçi kaynaklarda detaylı bir açıklama metni bulunmuyor.")
                            .font(.subheadline)
                            .foregroundStyle(AppColors.tertiaryText)
                            .italic()
                    }
                }
                .appCardStyle()
                .padding(.horizontal, AppSpacing.screenHorizontal)

                // MARK: - Additional Publishing Details Card
                VStack(alignment: .leading, spacing: 10) {
                    Text("Detaylı Bilgiler")
                        .font(.system(.headline, design: .serif).weight(.bold))
                        .foregroundStyle(AppColors.primaryText)
                        .padding(.bottom, 2)

                    if let pub = item.publisher {
                        BookDetailRow(title: "Yayınevi", value: pub)
                    }
                    if let date = item.publishedDate {
                        BookDetailRow(title: "Yayın Tarihi", value: date)
                    }
                    if let pages = item.pageCount {
                        BookDetailRow(title: "Sayfa Sayısı", value: "\(pages)")
                    }
                    if let isbn = item.isbn13 {
                        BookDetailRow(title: "ISBN-13", value: isbn)
                    }
                    if let langName = item.languageName ?? item.language.map({ LanguageDisplayName.name(for: $0) }), !langName.isEmpty {
                        BookDetailRow(title: "Dil", value: langName)
                    }
                }
                .appCardStyle()
                .padding(.horizontal, AppSpacing.screenHorizontal)

                Spacer(minLength: 40)
            }
        }
        .navigationTitle("Kitap İncelemesi")
        .navigationBarTitleDisplayMode(.inline)
        .paperBackground()
        .logViewAppearance("BookPreviewDetail")
        .onAppear {
            checkExistingBook()
        }
        .onChange(of: item.id) { _, _ in
            checkExistingBook()
        }
    }

}
