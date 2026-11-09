//
//  TopGenresSectionView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

extension GenreDistribution {
    private static let palette: [Color] = [.indigo, .purple, .teal, .blue, .orange, .pink, .green, .mint]
    var color: Color {
        Self.palette[paletteIndex % Self.palette.count]
    }
}

struct TopGenresSectionView: View {
    let topGenres: [GenreDistribution]
    @State private var expandedGenreName: String? = nil

    var body: some View {
        if !topGenres.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("En Çok Okunan Türler")
                            .font(AppTypography.cardTitle)
                            .foregroundStyle(AppColors.primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text("Tür altındaki kitapları görmek için dokunun.")
                            .font(.caption)
                            .foregroundStyle(AppColors.secondaryText)
                    }
                    Spacer()
                    Image(systemName: "square.grid.2x2.fill")
                        .foregroundStyle(AppColors.primary)
                }

                VStack(spacing: 12) {
                    ForEach(topGenres) { genre in
                        VStack(alignment: .leading, spacing: 8) {
                            Button {
                                withAnimation(.spring(response: 0.3)) {
                                    if expandedGenreName == genre.name {
                                        expandedGenreName = nil
                                    } else {
                                        expandedGenreName = genre.name
                                    }
                                }
                                HapticManager.selection()
                            } label: {
                                HStack {
                                    Circle()
                                        .fill(genre.color)
                                        .frame(width: 10, height: 10)
                                    Text(genre.name)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(AppColors.primaryText)
                                    Spacer()
                                    Text("\(genre.count) kitap")
                                        .font(.subheadline)
                                        .foregroundStyle(AppColors.secondaryText)
                                    Image(systemName: expandedGenreName == genre.name ? "chevron.up" : "chevron.down")
                                        .font(.caption2.bold())
                                        .foregroundStyle(AppColors.tertiaryText)
                                }
                            }
                            .buttonStyle(.plain)

                            if expandedGenreName == genre.name {
                                VStack(alignment: .leading, spacing: 8) {
                                    Divider()
                                    ForEach(genre.books) { book in
                                        NavigationLink(destination: BookDetailView(book: book)) {
                                            HStack(spacing: 10) {
                                                BookCoverView(book: book, width: 32, height: 48, cornerRadius: 4, shadowRadius: 2)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(book.title)
                                                        .font(.caption.bold())
                                                        .foregroundStyle(AppColors.primaryText)
                                                        .lineLimit(1)
                                                    if let author = book.authors.first {
                                                        Text(author)
                                                            .font(.caption2)
                                                            .foregroundStyle(AppColors.secondaryText)
                                                            .lineLimit(1)
                                                    }
                                                }
                                                Spacer()
                                                if let p = book.pageCount, p > 0 {
                                                    Text("\(p) sf")
                                                        .font(.caption2)
                                                        .foregroundStyle(AppColors.secondaryText)
                                                }
                                            }
                                            .padding(.vertical, 3)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.leading, 18)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }
                        if genre.id != topGenres.last?.id {
                            Divider()
                        }
                    }
                }
            }
            .appCardStyle()
        }
    }
}
