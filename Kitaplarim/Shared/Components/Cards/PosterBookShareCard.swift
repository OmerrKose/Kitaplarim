//
//  PosterBookShareCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct PosterBookShareCard: View {
    let book: Book
    let profileName: String

    init(book: Book, profileName: String) {
        self.book = book
        self.profileName = profileName
    }

    public var body: some View {
        ZStack {
            // Full-bleed Cover Image
            BookCoverView(
                book: book,
                width: nil,
                height: nil,
                cornerRadius: 0, // full-bleed share poster
                shadowRadius: 0
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()

            // Top & Bottom Scrim Gradients for perfect legibility
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [Color.black.opacity(0.72), Color.black.opacity(0.25), Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 110)

                Spacer()

                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.4), Color.black.opacity(0.88), Color.black.opacity(0.96)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 230)
            }

            // Foreground Content
            VStack(spacing: 0) {
                // Top Header Badges
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: book.status.icon)
                        Text(book.status.localizedKey)
                    }
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.2))
                    .clipShape(Capsule())

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: "rectangle.portrait.fill")
                        Text("Tam Kapak")
                    }
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.35))
                    .clipShape(Capsule())
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)

                Spacer()

                // Bottom Typography Overlay
                VStack(spacing: 6) {
                    Text(book.title)
                        .font(.system(size: 22, weight: .bold, design: .serif))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .lineLimit(3)
                        .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)

                    if !book.authors.isEmpty {
                        Text(book.authors.joined(separator: ", "))
                            .font(.system(size: 13, weight: .medium, design: .serif))
                            .foregroundStyle(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                            .lineLimit(1)
                    }

                    if let rating = book.rating, rating > 0 {
                        StarRatingDisplayView(
                            rating: rating,
                            font: .caption2,
                            unselectedColor: .white.opacity(0.3)
                        )
                        .padding(.top, 2)
                    }

                    Divider()
                        .background(Color.white.opacity(0.25))
                        .padding(.vertical, 6)

                    // Footer Branding
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(profileName.isEmpty ? "Kitaplarım" : profileName)
                                .font(.system(size: 10, weight: .bold, design: .serif))
                                .foregroundStyle(.white.opacity(0.8))
                            Text("kitaplarim.app")
                                .font(.system(size: 8))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Spacer()
                        Image(systemName: "books.vertical.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
    }
}
