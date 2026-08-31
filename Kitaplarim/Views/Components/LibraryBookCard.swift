//
//  LibraryBookCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.03.2026.
//

import SwiftUI

/// A rich 2-column vertical poster media card for the library grid view.
struct LibraryBookCard: View {
    let book: Book

    private let coverHeight: CGFloat = 215
    @State private var isPressed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {

            // ─── Vertical Cover with rounded frame & status pill ─────────
            ZStack(alignment: .bottomLeading) {
                BookCoverView(
                    book: book,
                    width: nil,
                    height: coverHeight,
                    cornerRadius: 12,
                    shadowRadius: 0
                )
                .frame(maxWidth: .infinity)
                .frame(height: coverHeight)

                // Dark gradient at bottom for badge contrast
                LinearGradient(
                    colors: [.clear, .black.opacity(0.55)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                // Status badge
                HStack(spacing: 4) {
                    Image(systemName: book.status.icon)
                        .font(.system(size: 8, weight: .bold))
                    Text(book.status.localizedKey)
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(book.status.color.opacity(0.9))
                .clipShape(Capsule())
                .padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            // ─── Title, Author & Metadata ───────────────────────────────────
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.subheadline.bold())
                    .lineLimit(2)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)

                if let author = book.authors.first {
                    Text(author)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                // In-card progress or rating
                if book.status == .reading, let total = book.pageCount, let curr = book.currentPage, total > 0 {
                    let ratio = min(1.0, Double(curr) / Double(total))
                    let color = Color.readingProgressColor(for: ratio)
                    VStack(alignment: .leading, spacing: 2) {
                        ProgressView(value: ratio)
                            .tint(color)
                            .scaleEffect(x: 1, y: 1.1, anchor: .center)
                        HStack {
                            Text("\(curr)/\(total) sf")
                                .font(.system(size: 9))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("%\(Int(ratio * 100))")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(color)
                        }
                    }
                    .padding(.top, 2)
                } else if let rating = book.rating, rating > 0 {
                    HStack(spacing: 2) {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= rating ? "star.fill" : "star")
                                .font(.system(size: 9))
                                .foregroundStyle(star <= rating ? Color.orange : Color(.systemGray4))
                        }
                    }
                    .padding(.top, 2)
                }
            }
            .padding(.horizontal, 2)
            .padding(.bottom, 2)
        }
        .padding(8)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
        .scaleEffect(isPressed ? 0.97 : 1.0)
        .animation(AppAnimation.springSnappy, value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}
