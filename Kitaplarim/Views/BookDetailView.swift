//
//  BookDetailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct BookDetailView: View {
    @Bindable var book: Book
    @Query(sort: \LibraryList.name) private var allLists: [LibraryList]
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header with blurred background
                ZStack(alignment: .bottom) {
                    GeometryReader { proxy in
                        let minY = proxy.frame(in: .global).minY
                        let height = proxy.size.height + (minY > 0 ? minY : 0)

                        if let url = book.thumbnailURL {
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
                    
                    // Book Cover & Title
                    VStack(spacing: 16) {
                        if let url = book.thumbnailURL {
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
                            Text(book.title)
                                .font(.title2.bold())
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.white)
                                .shadow(radius: 2)

                            if !book.authors.isEmpty {
                                Text(book.authors.joined(separator: ", "))
                                    .font(.headline)
                                    .foregroundStyle(.white.opacity(0.9))
                                    .multilineTextAlignment(.center)
                                    .shadow(radius: 2)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 40)
                    .offset(y: 20) // Push down slightly
                }
                .frame(height: 350)
                
                // Content Body
                VStack(spacing: 24) {
                    // Status Picker
                    Picker("Status", selection: $book.status) {
                        ForEach(ReadingStatus.allCases) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .padding(.top, 30) // Extra padding for overlap
                    
                    // Lists Section
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Lists")
                            .font(.headline)
                            .padding(.horizontal)

                        if allLists.isEmpty {
                            Text("No lists available. Create one in the Lists tab.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(allLists) { list in
                                        listToggle(for: list)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }

                    Divider().padding(.horizontal)

                    // Description
                    if let description = book.descriptionText, !description.isEmpty {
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

                    // Details Grid
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Details")
                            .font(.headline)

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), alignment: .top)], alignment: .leading, spacing: 16) {
                            if let publisher = book.publisher {
                                DetailItem(title: "Publisher", value: publisher)
                            }
                            if let date = book.publishedDate {
                                DetailItem(title: "Published", value: date)
                            }
                            if let pages = book.pageCount {
                                DetailItem(title: "Pages", value: "\(pages)")
                            }
                            if let isbn = book.isbn {
                                DetailItem(title: "ISBN", value: isbn)
                            }
                            if let genre = book.genre {
                                DetailItem(title: "Genre", value: genre)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 40)
                }
                .background(Color(uiColor: .systemBackground))
                .cornerRadius(20)
                .offset(y: -20) // Slight overlap
            }
        }
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func listToggle(for list: LibraryList) -> some View {
        let isSelected = book.lists?.contains(list) ?? false

        return Button {
            withAnimation {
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
            .font(.subheadline.bold())
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? Color.indigo : Color(uiColor: .secondarySystemBackground))
            .clipShape(Capsule())
        }
    }
}

struct DetailItem: View {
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
