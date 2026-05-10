//
//  BookSearchRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI

struct BookSearchRow: View {
    let item: BookItem
    let onAdd: (ReadingStatus) -> Void
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            if let url = item.thumbnailURL {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle().foregroundStyle(.gray.opacity(0.3))
                }
                .frame(width: 60, height: 90)
                .cornerRadius(8)
            } else {
                Rectangle()
                    .foregroundStyle(.gray.opacity(0.3))
                    .frame(width: 60, height: 90)
                    .cornerRadius(8)
                    .overlay {
                        Image(systemName: "book.closed")
                            .foregroundStyle(.gray)
                    }
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(.headline)
                    .lineLimit(2)
                
                if !item.authors.isEmpty {
                    Text(item.authors.joined(separator: ", "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                
                if let genre = item.genre {
                     Text(genre)
                         .font(.caption2.bold())
                         .padding(.horizontal, 8)
                         .padding(.vertical, 4)
                         .background(.indigo.opacity(0.15))
                         .foregroundStyle(.indigo)
                         .cornerRadius(8)
                 }
                
                if let year = item.publishedDate?.prefix(4) {
                    Text(String(year))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            Menu {
                ForEach(ReadingStatus.allCases) { status in
                    Button {
                        onAdd(status)
                    } label: {
                        Text(status.rawValue)
                        if status == .wantToRead {
                            Image(systemName: "bookmark")
                        } else if status == .reading {
                            Image(systemName: "book")
                        } else {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.blue)
                    .clipShape(Circle())
                    .shadow(radius: 2)
            }
            .menuStyle(.button)
            .buttonStyle(.borderless)
        }
        .contentShape(Rectangle()) // Make entire row tappable for NavigationLink
        .padding(12)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}
