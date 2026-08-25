//
//  LibraryBookRow.swift
//  Kitaplarim
//

import SwiftUI

/// Modern list row for a book in the library.
struct LibraryBookRow: View {
    let book: Book
    var searchText: String = ""

    var body: some View {
        HStack(spacing: 14) {
            // Cover
            ZStack(alignment: .bottom) {
                coverImage
                    .frame(width: 52, height: 74)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous))
                
                // Reading progress indicator
                if book.status == .reading, let pageCount = book.pageCount, let currentPage = book.currentPage, pageCount > 0 {
                    GeometryReader { geo in
                        let ratio = min(max(CGFloat(currentPage) / CGFloat(pageCount), 0), 1)
                        RoundedRectangle(cornerRadius: 1)
                            .fill(AppColors.primary)
                            .frame(width: geo.size.width * ratio, height: 2)
                    }
                    .frame(height: 2)
                    .frame(width: 52)
                    .padding(.bottom, -6)
                }
            }
            .appShadow(AppShadow.card)

            // Info
            VStack(alignment: .leading, spacing: 5) {
                Text(book.title)
                    .font(.system(.body, design: .default, weight: .semibold))
                    .lineLimit(2)

                if let author = book.authors.first {
                    Text(author)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer().frame(height: 2)

                statusBadge(for: book.status)
            }

            Spacer()

            // Rating dots or chevron placeholder
            if let rating = book.rating, rating > 0 {
                HStack(spacing: 2) {
                    ForEach(0..<5) { i in
                        Image(systemName: i < rating ? "star.fill" : "star")
                            .font(.system(size: 9))
                            .foregroundColor(Color.yellow)
                    }
                }
                .padding(.trailing, 2)
            }
        }
        .padding(.vertical, 6)
    }

    // MARK: - Cover

    @ViewBuilder
    private var coverImage: some View {
        if let data = book.coverImageData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage).resizable().aspectRatio(contentMode: .fill)
        } else if let url = book.thumbnailURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let img): img.resizable().aspectRatio(contentMode: .fill)
                case .empty: SkeletonShape(height: 74, cornerRadius: AppRadius.sm)
                case .failure: placeholder
                @unknown default: placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: AppRadius.sm)
            .foregroundStyle(Color(uiColor: .tertiarySystemFill))
            .overlay {
                Image(systemName: "book.closed")
                    .foregroundStyle(.gray.opacity(0.5))
                    .font(.title3)
            }
    }

    // MARK: - Status Badge

    @ViewBuilder
    private func statusBadge(for status: ReadingStatus) -> some View {
        HStack(spacing: 4) {
            Image(systemName: status.icon)
                .font(.system(size: 9, weight: .bold))
            Text(LocalizedStringKey(status.rawValue))
                .font(.system(size: 11, weight: .bold))
        }
        .foregroundStyle(status.color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(status.color.opacity(0.12))
        .clipShape(Capsule())
    }

}
