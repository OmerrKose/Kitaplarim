//
//  LibraryBookRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI

struct LibraryBookRow: View {
    let book: Book
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let coverData = book.coverImageData, let uiImage = UIImage(data: coverData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 50, height: 75)
                    .cornerRadius(6)
                    .clipped()
            } else if let url = book.thumbnailURL {
                AsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle().foregroundStyle(.gray.opacity(0.3))
                }
                .frame(width: 50, height: 75)
                .cornerRadius(6)
            } else {
                Rectangle()
                    .foregroundStyle(.gray.opacity(0.3))
                    .frame(width: 50, height: 75)
                    .cornerRadius(6)
                    .overlay {
                        Image(systemName: "book.closed")
                            .foregroundStyle(.gray)
                    }
                } else {
                    Color(uiColor: .secondarySystemBackground)
                        .overlay(Image(systemName: "book.closed").foregroundStyle(.secondary))
                }
            }
            .frame(width: 60, height: 90)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(book.title)
                    .font(.headline)
                    .lineLimit(2)
                    .foregroundStyle(.primary)
                
                if !book.authors.isEmpty {
                    Text(book.authors.joined(separator: ", "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                
                HStack {
                    if let genre = book.genre {
                        Text(genre)
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.secondary.opacity(0.1))
                            .foregroundStyle(.secondary)
                            .clipShape(Capsule())
                    }

                    Spacer()

                    // Status Badge
                    statusView(for: book.status)
                }
            }
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private func statusView(for status: ReadingStatus) -> some View {
        HStack(spacing: 4) {
            Image(systemName: statusIcon(for: status))
            Text(status.rawValue)
        }
        .font(.caption.bold())
        .foregroundStyle(statusColor(status))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(statusColor(status).opacity(0.1))
        .clipShape(Capsule())
    }

    private func statusIcon(for status: ReadingStatus) -> String {
        switch status {
        case .wantToRead: return "bookmark.fill"
        case .reading: return "book.fill"
        case .read: return "checkmark.circle.fill"
        }
    }
    
    private func statusColor(_ status: ReadingStatus) -> Color {
        switch status {
        case .wantToRead: return .orange
        case .reading: return .blue
        case .read: return .green
        }
    }
}
