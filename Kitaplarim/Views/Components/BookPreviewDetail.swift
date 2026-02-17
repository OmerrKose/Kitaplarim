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
            VStack(spacing: 0) {
                // Header
                ZStack(alignment: .bottom) {
                    GeometryReader { proxy in
                        let minY = proxy.frame(in: .global).minY
                        let height = proxy.size.height + (minY > 0 ? minY : 0)

                        if let url = item.thumbnailURL {
                            CachedAsyncImage(url: url) { image in
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: proxy.size.width, height: height)
                                    .clipped()
                                    .blur(radius: 20)
                                    .overlay(Color.black.opacity(0.4))
                                    .offset(y: minY > 0 ? -minY : 0)
                            } placeholder: {
                                Color.gray.opacity(0.3)
                            }
                        } else {
                            Color.gray.opacity(0.3)
                        }
                    }
                    .frame(height: 350)
                    
                    VStack(spacing: 16) {
                        if let url = item.thumbnailURL {
                            CachedAsyncImage(url: url) { image in
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 140, height: 210)
                                    .cornerRadius(12)
                                    .shadow(radius: 10, y: 5)
                            } placeholder: {
                                Rectangle()
                                    .foregroundStyle(.gray.opacity(0.3))
                                    .frame(width: 140, height: 210)
                                    .cornerRadius(12)
                            }
                        } else {
                            Rectangle()
                                .foregroundStyle(.gray.opacity(0.3))
                                .frame(width: 140, height: 210)
                                .cornerRadius(12)
                                .overlay(Image(systemName: "book.closed").font(.largeTitle).foregroundStyle(.white))
                        }
                        
                        VStack(spacing: 4) {
                            Text(item.title)
                                .font(.title2.bold())
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.white)
                                .shadow(radius: 2)

                            if !item.authors.isEmpty {
                                Text(item.authors.joined(separator: ", "))
                                    .font(.headline)
                                    .foregroundStyle(.white.opacity(0.9))
                                    .multilineTextAlignment(.center)
                                    .shadow(radius: 2)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 40)
                    .offset(y: 20)
                }
                .frame(height: 350)
                
                VStack(spacing: 24) {
                    // Add Button
                    Menu {
                        ForEach(ReadingStatus.allCases) { status in
                            Button {
                                onAdd(status)
                                dismiss()
                            } label: {
                                Label(status.rawValue, systemImage: statusIcon(for: status))
                            }
                        }
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add to Library")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)
                    .padding(.top, 30)
                    
                    Divider().padding(.horizontal)

                    if let description = item.description {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description")
                                .font(.headline)
                            Text(description)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal)
                    }

                    Divider().padding(.horizontal)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Details")
                            .font(.headline)

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), alignment: .top)], alignment: .leading, spacing: 16) {
                            if let publisher = item.publisher {
                                PreviewDetailItem(title: "Publisher", value: publisher)
                            }
                            if let date = item.publishedDate {
                                PreviewDetailItem(title: "Published", value: date)
                            }
                            if let pages = item.pageCount {
                                PreviewDetailItem(title: "Pages", value: "\(pages)")
                            }
                            if let isbn = item.isbn13 {
                                PreviewDetailItem(title: "ISBN", value: isbn)
                            }
                            if let genre = item.genre {
                                PreviewDetailItem(title: "Genre", value: genre)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 40)
                }
                .background(Color(uiColor: .systemBackground))
                .cornerRadius(20)
                .offset(y: -20)
            }
        }
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func statusIcon(for status: ReadingStatus) -> String {
        switch status {
        case .wantToRead: return "bookmark"
        case .reading: return "book"
        case .read: return "checkmark"
        }
    }
}

private struct PreviewDetailItem: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .lineLimit(2)
        }
    }
}
