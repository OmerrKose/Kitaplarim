//
//  LibraryBookCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.03.2026.
//

import SwiftUI

/// A fixed-size poster card for the library grid view.
struct LibraryBookCard: View {
    let book: Book

    private let coverHeight: CGFloat = 160
    @State private var isPressed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // ─── Cover with gradient + badge ─────────────────────
            ZStack(alignment: .bottomLeading) {
                BookCoverView(
                    book: book,
                    width: nil,
                    height: coverHeight,
                    cornerRadius: AppRadius.card,
                    shadowRadius: 0
                )
                .frame(maxWidth: .infinity)
                .frame(height: coverHeight)

                // Dark gradient at bottom so badge is always readable
                LinearGradient(
                    colors: [.clear, .black.opacity(0.55)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                // Status badge overlaid on lower-left of cover
                HStack(spacing: 3) {
                    Image(systemName: book.status.icon).font(.system(size: 8, weight: .bold))
                    Text(book.status.localizedKey).font(.system(size: 9, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 7).padding(.vertical, 3)
                .background(book.status.color.opacity(0.85))
                .clipShape(Capsule())
                .padding(7)
            }
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
            .appShadow(AppShadow.card)

            // ─── Title & Author ───────────────────────────────────
            VStack(alignment: .leading, spacing: 2) {
                Text(book.title)
                    .font(.caption.bold())
                    .lineLimit(2)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let author = book.authors.first {
                    Text(author)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(" ").font(.caption2)
                }
            }
            .padding(.top, 6)
            .padding(.horizontal, 2)
            // Fixed height text area — short-title cards same height as long ones
            .frame(height: 52, alignment: .top)
        }
        .frame(maxWidth: .infinity)
        .scaleEffect(isPressed ? 0.97 : 1.0)
        .animation(AppAnimation.springSnappy, value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}
