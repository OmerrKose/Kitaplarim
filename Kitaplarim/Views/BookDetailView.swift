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
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack(alignment: .top, spacing: 20) {
                    if let url = book.thumbnailURL {
                        AsyncImage(url: url) { image in
                            image.resizable().aspectRatio(contentMode: .fit)
                        } placeholder: {
                            Rectangle().foregroundStyle(.gray.opacity(0.3))
                        }
                        .frame(width: 100, height: 150)
                        .cornerRadius(8)
                        .shadow(radius: 4)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text(book.title)
                            .font(.title2)
                            .bold()
                        
                        if !book.authors.isEmpty {
                            Text(book.authors.joined(separator: ", "))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                        }
                        
                        if let publisher = book.publisher {
                            Text(publisher)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        
                        Picker("Status", selection: $book.status) {
                            ForEach(ReadingStatus.allCases) { status in
                                Text(status.rawValue).tag(status)
                            }
                        }
                        .pickerStyle(.menu)
                        .buttonStyle(.bordered)
                        .tint(.primary)
                    }
                }
                .padding()
                
                // Lists
                VStack(alignment: .leading) {
                    Text("Lists")
                        .font(.headline)
                        .padding(.horizontal)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(allLists) { list in
                                Toggle(isOn: Binding(
                                    get: { book.lists?.contains(list) ?? false },
                                    set: { isSelected in
                                        if isSelected {
                                            if book.lists == nil { book.lists = [] }
                                            book.lists?.append(list)
                                        } else {
                                            book.lists?.removeAll(where: { $0.id == list.id })
                                        }
                                    }
                                )) {
                                    Text(list.name)
                                }
                                .toggleStyle(.button)
                                .tint(.indigo)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                
                // Description
                if let description = book.descriptionText {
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
                        if let isbn = book.isbn {
                            GridRow {
                                Text("ISBN")
                                    .foregroundStyle(.secondary)
                                Text(isbn)
                            }
                        }
                        if let pages = book.pageCount {
                            GridRow {
                                Text("Pages")
                                    .foregroundStyle(.secondary)
                                Text("\(pages)")
                            }
                        }
                        if let date = book.publishedDate {
                            GridRow {
                                Text("Published")
                                    .foregroundStyle(.secondary)
                                Text(date)
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}
