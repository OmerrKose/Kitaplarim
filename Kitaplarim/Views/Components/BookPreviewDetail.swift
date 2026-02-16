//
//  BookPreviewDetail.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI

struct BookPreviewDetail: View {
    let item: BookItem
    let onAdd: (ReadingStatus) -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack(alignment: .top, spacing: 20) {
                    if let url = item.thumbnailURL {
                        AsyncImage(url: url) { image in
                            image.resizable().aspectRatio(contentMode: .fit)
                        } placeholder: {
                            Rectangle().foregroundStyle(.gray.opacity(0.3))
                        }
                        .frame(width: 120, height: 180)
                        .cornerRadius(12)
                        .shadow(radius: 8)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.title)
                            .font(.title2)
                            .bold()
                        
                        if !item.authors.isEmpty {
                            Text(item.authors.joined(separator: ", "))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                        }
                        
                        if let publisher = item.publisher {
                            Text(publisher)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        
                        // Add Button
                        Menu {
                            ForEach(ReadingStatus.allCases) { status in
                                Button {
                                    onAdd(status)
                                    dismiss()
                                } label: {
                                    Text(status.rawValue)
                                }
                            }
                        } label: {
                            Label("Add to Library", systemImage: "plus")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 8)
                    }
                }
                .padding()
                
                // Description
                if let description = item.description {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Description")
                            .font(.headline)
                        Text(description)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                }
                
                // Details
                VStack(alignment: .leading, spacing: 8) {
                    Text("Details")
                        .font(.headline)
                    
                    Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 8) {
                        if let isbn = item.isbn13 {
                            GridRow {
                                Text("ISBN")
                                    .foregroundStyle(.secondary)
                                Text(isbn)
                            }
                        }
                        if let pages = item.pageCount {
                            GridRow {
                                Text("Pages")
                                    .foregroundStyle(.secondary)
                                Text("\(pages)")
                            }
                        }
                        if let date = item.publishedDate {
                            GridRow {
                                Text("Published")
                                    .foregroundStyle(.secondary)
                                Text(date)
                            }
                        }
                        if let genre = item.genre {
                            GridRow {
                                Text("Genre")
                                    .foregroundStyle(.secondary)
                                Text(genre)
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Book Details")
        .navigationBarTitleDisplayMode(.inline)
    }
}
