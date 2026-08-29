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
            VStack(spacing: 24) {
                // MARK: - Hero Cover Art
                VStack(spacing: 16) {
                    BookCoverView(
                        item: item,
                        width: 160,
                        height: 240,
                        cornerRadius: 8,
                        shadowRadius: 12,
                        shadowY: 6
                    )

                    // Title & Author
                    VStack(spacing: 6) {
                        Text(item.title)
                            .font(.title2)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.primary)
                            .padding(.horizontal)

                        if !item.authors.isEmpty {
                            Text(item.authors.joined(separator: ", "))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    }
                }
                .padding(.top, 24)

                // MARK: - App Store Style Meta Stats Banner
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 24) {
                        Spacer(minLength: 8)
                        if let date = item.publishedDate {
                            MetaStatBox(title: "YAYIN", value: String(date.prefix(4)))
                        }
                        if let genre = item.genre {
                            MetaStatBox(title: "TÜR", value: genre)
                        }
                        if let pages = item.pageCount {
                            MetaStatBox(title: "SAYFA", value: "\(pages)")
                        }
                        if let publisher = item.publisher {
                            MetaStatBox(title: "YAYINEVİ", value: publisher)
                        }
                        if let isbn = item.isbn13 {
                            MetaStatBox(title: "ISBN", value: isbn)
                        }
                        Spacer(minLength: 8)
                    }
                }
                .padding(.bottom, 8)

                // MARK: - Primary Action Button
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
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Kütüphaneye Ekle")
                    }
                    .font(.headline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.indigo)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                    .padding(.horizontal, 24)
                }

                Divider().padding(.horizontal, 24).padding(.top, 8)

                // MARK: - Description Area
                VStack(alignment: .leading, spacing: 12) {
                    Text("Kitap Hakkında")
                        .font(.title3.bold())

                    if let description = item.description, !description.isEmpty {
                        Text(description)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .lineSpacing(6)
                    } else {
                        Text("Bu kitap için herhangi bir açıklama bulunmuyor.")
                            .font(.body)
                            .foregroundStyle(.secondary.opacity(0.8))
                            .italic()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                
                Spacer(minLength: 60)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(uiColor: .systemGroupedBackground))
        .logViewAppearance("BookPreviewDetail")
    }
}
