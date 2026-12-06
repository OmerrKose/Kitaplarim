//
//  BookPreviewDetail.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI

struct BookPreviewDetail: View {
    let item: BookItem
    let existingBook: Book?
    let onAdd: (ReadingStatus) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // MARK: - Hero Cover Art
                VStack(spacing: 16) {
                    BookCoverView(
                        item: item,
                        width: 140,
                        height: 210,
                        cornerRadius: AppRadius.cover,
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

                // MARK: - App Store Style Meta Stats Banner (Yayın · Tür · Sayfa)
                HStack(alignment: .top, spacing: 24) {
                    if let date = item.publishedDate {
                        MetaStatBox(title: "YAYIN", value: String(date.prefix(4)))
                    }
                    if let genre = item.genre {
                        MetaStatBox(title: "TÜR", value: genre, maxWidth: 130)
                    }
                    if let pages = item.pageCount {
                        MetaStatBox(title: "SAYFA", value: "\(pages)")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, AppSpacing.screenHorizontal)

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
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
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

                    if let genre = item.genre {
                        BookDetailRow(title: "Tür", value: genre)
                    }
                    if !additionalSubjects.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Konular")
                                .font(.subheadline)
                                .foregroundStyle(AppColors.secondaryText)

                            SubjectChipsWrapLayout(spacing: 6) {
                                ForEach(additionalSubjects, id: \.self) { subject in
                                    Text(subject)
                                        .font(AppTypography.captionBold)
                                        .foregroundStyle(AppColors.textPrimary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(AppColors.card)
                                        .clipShape(Capsule())
                                        .appCapsuleBorder(color: AppColors.border)
                                }
                            }
                        }
                        .padding(.vertical, 2)
                    }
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
    }

    private var additionalSubjects: [String] {
        guard let raw = item.categories, !raw.isEmpty else { return [] }
        let genreFolded = item.genre?.searchFolded ?? ""
        var seen = Set<String>()
        if !genreFolded.isEmpty { seen.insert(genreFolded) }
        var result: [String] = []
        for entry in raw {
            let trimmed = entry.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let folded = trimmed.searchFolded
            if seen.insert(folded).inserted {
                result.append(trimmed)
                if result.count == 3 { break }
            }
        }
        return result
    }
}

private struct SubjectChipsWrapLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var rowWidth: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if rowWidth > 0 && rowWidth + spacing + size.width > maxWidth {
                totalHeight += rowHeight + spacing
                maxRowWidth = max(maxRowWidth, rowWidth)
                rowWidth = size.width
                rowHeight = size.height
            } else {
                rowWidth = rowWidth > 0 ? rowWidth + spacing + size.width : size.width
                rowHeight = max(rowHeight, size.height)
            }
        }
        totalHeight += rowHeight
        maxRowWidth = max(maxRowWidth, rowWidth)
        return CGSize(width: maxRowWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
