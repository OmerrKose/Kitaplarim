//
//  LibraryBookRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI

struct LibraryBookRow: View {
    let book: Book
    var searchText: String = ""

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Cover + date stacked on the left
            VStack(spacing: 4) {
                coverImage
                    .frame(width: 60, height: 90)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)

                dateLabel
                    .font(.system(size: 9, weight: .regular))
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }
            .frame(width: 60)

            // Text content
            VStack(alignment: .leading, spacing: 5) {
                Text(highlighted(book.title, query: searchText))
                    .font(.headline)
                    .lineLimit(2)

                if !book.authors.isEmpty {
                    Text(book.authors.joined(separator: ", "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if let rating = book.rating, rating > 0 {
                    HStack(spacing: 2) {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= rating ? "star.fill" : "star")
                                .font(.caption2)
                                .foregroundStyle(star <= rating ? .yellow : .secondary.opacity(0.4))
                        }
                    }
                }

                HStack {
                    if let genre = book.genre {
                        Text(genre)
                            .font(.caption2.bold())
                            .padding(.horizontal, 6).padding(.vertical, 3)
                            .background(Color.secondary.opacity(0.1))
                            .foregroundStyle(.secondary)
                            .clipShape(Capsule())
                    }
                    Spacer()
                    statusView(for: book.status)
                }
            }
        }
        .padding(.vertical, 6)
    }

    // MARK: - Cover

    @ViewBuilder
    private var coverImage: some View {
        if let coverData = book.coverImageData, let uiImage = UIImage(data: coverData) {
            Image(uiImage: uiImage)
                .resizable().aspectRatio(contentMode: .fill)
        } else if let url = book.thumbnailURL {
            AsyncImage(url: url) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Rectangle().foregroundStyle(.gray.opacity(0.3))
            }
        } else {
            Rectangle()
                .foregroundStyle(.gray.opacity(0.3))
                .overlay { Image(systemName: "book.closed").foregroundStyle(.gray) }
        }
    }

    // MARK: - Date (shown below cover)

    @ViewBuilder
    private var dateLabel: some View {
        if book.status == .read, let finished = book.finishedDate {
            Text(finished.formatted(.dateTime.day().month(.abbreviated)))
        } else {
            Text(book.addedDate.formatted(.dateTime.day().month(.abbreviated)))
        }
    }

    // MARK: - Search Highlight

    private func highlighted(_ text: String, query: String) -> AttributedString {
        var attributed = AttributedString(text)
        guard !query.isEmpty else { return attributed }
        let normalizedQuery = query.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        let normalizedText  = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        var searchStart = normalizedText.startIndex
        while let range = normalizedText.range(of: normalizedQuery, range: searchStart..<normalizedText.endIndex) {
            // Map range from normalized string back to original by character offset
            let startOffset = normalizedText.distance(from: normalizedText.startIndex, to: range.lowerBound)
            let length      = normalizedText.distance(from: range.lowerBound, to: range.upperBound)
            let origStart   = text.index(text.startIndex, offsetBy: startOffset, limitedBy: text.endIndex) ?? text.endIndex
            let origEnd     = text.index(origStart, offsetBy: length, limitedBy: text.endIndex) ?? text.endIndex
            if let attrS = AttributedString.Index(origStart, within: attributed),
               let attrE = AttributedString.Index(origEnd,   within: attributed) {
                attributed[attrS..<attrE].foregroundColor = UIColor.systemIndigo
                attributed[attrS..<attrE].font = UIFont.boldSystemFont(ofSize: UIFont.labelFontSize)
            }
            searchStart = range.upperBound
        }
        return attributed
    }

    // MARK: - Status Badge

    @ViewBuilder
    private func statusView(for status: ReadingStatus) -> some View {
        HStack(spacing: 4) {
            Image(systemName: statusIcon(for: status))
            Text(status.rawValue)
        }
        .font(.caption.bold())
        .foregroundStyle(statusColor(status))
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(statusColor(status).opacity(0.1))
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
