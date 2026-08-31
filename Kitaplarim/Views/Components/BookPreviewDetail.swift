//
//  BookPreviewDetail.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct BookPreviewDetail: View {
    let item: BookItem
    let onAdd: (ReadingStatus) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var allBooks: [Book]

    @State private var selectedStatus: ReadingStatus = .wantToRead

    private var existingBook: Book? {
        if let isbn = item.isbn13, !isbn.isEmpty {
            if let match = allBooks.first(where: { $0.isbn == isbn }) { return match }
        }
        let normalized = item.title.lowercased().trimmingCharacters(in: .whitespaces)
        return allBooks.first { $0.title.lowercased().trimmingCharacters(in: .whitespaces) == normalized }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // MARK: - Hero Cover Art
                VStack(spacing: 16) {
                    BookCoverView(
                        item: item,
                        width: 150,
                        height: 225,
                        cornerRadius: 10,
                        shadowRadius: 16,
                        shadowY: 8
                    )

                    // Title & Authors
                    VStack(spacing: 6) {
                        Text(item.title)
                            .font(.title2.bold())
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
                .padding(.top, 16)

                // MARK: - App Store Style Meta Stats Banner
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        Spacer(minLength: 4)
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
                        Spacer(minLength: 4)
                    }
                }

                // MARK: - Add or Status Changer Action Button
                if let existing = existingBook {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.headline)
                        Text("Kütüphanenizde:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        ReadingStatusBadge(status: existing.status)
                        Spacer()
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal, 20)
                } else {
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
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                            Text("Kütüphaneye Ekle")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.indigo)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .indigo.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    .padding(.horizontal, 20)
                }

                // MARK: - Genre Chip
                if let genre = item.genre {
                    HStack {
                        Text(genre)
                            .font(.caption.bold())
                            .foregroundStyle(.indigo)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.indigo.opacity(0.12))
                            .clipShape(Capsule())
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                }

                // MARK: - Description Area
                VStack(alignment: .leading, spacing: 10) {
                    Text("Kitap Özeti & Açıklama")
                        .font(.headline)

                    if let description = item.description, !description.isEmpty {
                        Text(description)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .lineSpacing(6)
                    } else {
                        Text("Bu eser için çevrimiçi kaynaklarda detaylı bir açıklama metni bulunmuyor.")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                            .italic()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal, 20)

                // MARK: - Additional Publishing Details Card
                VStack(alignment: .leading, spacing: 10) {
                    Text("Detaylı Bilgiler")
                        .font(.headline)
                        .padding(.bottom, 2)

                    if let pub = item.publisher {
                        detailRow(title: "Yayınevi", value: pub)
                    }
                    if let date = item.publishedDate {
                        detailRow(title: "Yayın Tarihi", value: date)
                    }
                    if let pages = item.pageCount {
                        detailRow(title: "Sayfa Sayısı", value: "\(pages)")
                    }
                    if let isbn = item.isbn13 {
                        detailRow(title: "ISBN-13", value: isbn)
                    }
                }
                .padding(18)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal, 20)

                Spacer(minLength: 40)
            }
        }
        .navigationTitle("Kitap İncelemesi")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground))
        .logViewAppearance("BookPreviewDetail")
    }

    private func detailRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 2)
    }
}
