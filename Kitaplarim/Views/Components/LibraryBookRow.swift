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
            coverImage
                .frame(width: 52, height: 74)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .shadow(color: .black.opacity(0.18), radius: 3, x: 0, y: 2)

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
                VStack(spacing: 2) {
                    ForEach(0..<5) { i in
                        Circle()
                            .fill(i < rating ? Color.yellow : Color.gray.opacity(0.2))
                            .frame(width: 5, height: 5)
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
                default: placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 8)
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
            Image(systemName: statusIcon(for: status))
                .font(.system(size: 9, weight: .bold))
            Text(LocalizedStringKey(status.rawValue))
                .font(.system(size: 11, weight: .bold))
        }
        .foregroundStyle(statusColor(status))
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(statusColor(status).opacity(0.12))
        .clipShape(Capsule())
    }

    private func statusIcon(for status: ReadingStatus) -> String {
        switch status {
        case .wantToRead: return "bookmark.fill"
        case .reading:    return "book.fill"
        case .read:       return "checkmark.circle.fill"
        }
    }

    private func statusColor(_ status: ReadingStatus) -> Color {
        switch status {
        case .wantToRead: return .orange
        case .reading:    return .blue
        case .read:       return .green
        }
    }
}
