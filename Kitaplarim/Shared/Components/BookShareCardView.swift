//
//  BookShareCardView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

enum BookCardLayoutStyle: String, CaseIterable, Identifiable {
    case standard = "Klasik"
    case poster   = "Büyük Kapak"
    case compact  = "Kompakt"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .standard: return "rectangle.portrait"
        case .poster:   return "rectangle.portrait.fill"
        case .compact:  return "rectangle.grid.1x2"
        }
    }
}

struct BookShareSheet: View {
    let book: Book
    @Environment(\.dismiss) private var dismiss
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"

    @State private var selectedTheme: QuoteCardTheme = .parchment
    @State private var layoutStyle: BookCardLayoutStyle = .standard
    @State private var toast: ToastMessage? = nil
    @State private var showPhotoDeniedAlert = false

    private var deepLinkURLText: String {
        "kitaplarim://book/\(book.id.uuidString)"
    }

    private var shareText: String {
        var text = "📖 \(book.title)"
        if !book.authors.isEmpty {
            text += "\n✍️ \(book.authors.joined(separator: ", "))"
        }
        if let rating = book.rating, rating > 0 {
            text += "\n⭐️ \(rating)/5 Yıldız"
        }
        if let pages = book.pageCount {
            text += "\n📄 \(pages) Sayfa"
        }
        text += "\n\n📲 \(profileName.isEmpty ? "Kitaplarım" : profileName) uygulamasında görüntüle: \(deepLinkURLText)"
        return text
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                // Swipeable Card Carousel with Tap-to-Cycle Layout
                TabView(selection: $selectedTheme) {
                    ForEach(QuoteCardTheme.allCases) { theme in
                        Button {
                            cycleLayout()
                        } label: {
                            bookCardRenderView(for: theme, layout: layoutStyle)
                                .frame(maxWidth: 320, maxHeight: 470)
                                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                                        .stroke(theme.isLight && layoutStyle != .poster ? Color.black.opacity(0.08) : Color.white.opacity(0.14), lineWidth: 1)
                                )
                                .shadow(color: theme.isLight && layoutStyle != .poster ? Color.black.opacity(0.12) : Color.black.opacity(0.35), radius: 20, x: 0, y: 10)
                        }
                        .buttonStyle(PlainCardPressButtonStyle())
                        .tag(theme)
                        .padding(.vertical, 6)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(maxHeight: .infinity)

                // Layout Tap Hint
                HStack(spacing: 5) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 10))
                    Text("Düzen: \(layoutStyle.rawValue) • Değiştirmek için dokunun")
                        .font(AppTypography.captionSmall)
                }
                .foregroundStyle(AppColors.textTertiary)
                .padding(.bottom, 4)
                // Theme Selection Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(QuoteCardTheme.allCases) { theme in
                            let isSelected = selectedTheme == theme
                            Button {
                                withAnimation(.spring(response: 0.25)) {
                                    selectedTheme = theme
                                }
                                HapticManager.selection()
                            } label: {
                                HStack(spacing: 7) {
                                    ZStack {
                                        Circle()
                                            .fill(theme.swatchColor)
                                            .frame(width: 12, height: 12)
                                            .overlay(
                                                Circle()
                                                    .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                                            )

                                        if isSelected {
                                            Circle()
                                                .strokeBorder(Color.white, lineWidth: 1.5)
                                                .frame(width: 17, height: 17)
                                        }
                                    }
                                    .frame(width: 18, height: 18)

                                    Text(theme.rawValue)
                                        .font(AppTypography.captionSmall.bold())
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(isSelected ? AppColors.primaryFill : AppColors.card)
                                .foregroundStyle(isSelected ? AppColors.onPrimaryFill : AppColors.textPrimary)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule()
                                        .strokeBorder(isSelected ? Color.white.opacity(0.3) : AppColors.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 2)
                // Horizontal Action Buttons (Pinned cleanly to bottom)
                ShareCardActionButtons(
                    previewTitle: book.title,
                    shareDeepLinkText: shareText,
                    toast: $toast,
                    showPhotoDeniedAlert: $showPhotoDeniedAlert,
                    onRenderImage: {
                        renderCardToImage(theme: selectedTheme)
                    }
                )
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .background(AppColors.groupedBackground.ignoresSafeArea())
            .navigationTitle("Kitabı Paylaş")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .toast($toast)
            .photoPermissionAlert(isPresented: $showPhotoDeniedAlert)
            .logViewAppearance("BookShareSheet")
        }
    }

    private func cycleLayout() {
        withAnimation(AppAnimation.springSnappy) {
            switch layoutStyle {
            case .standard: layoutStyle = .poster
            case .poster:   layoutStyle = .compact
            case .compact:  layoutStyle = .standard
            }
        }
        HapticManager.selection()
    }

    // MARK: - Visual Book Card with Layout Variations
    @ViewBuilder
    private func bookCardRenderView(for theme: QuoteCardTheme, layout: BookCardLayoutStyle) -> some View {
        if layout == .poster {
            fullBleedPosterCard(theme: theme)
        } else {
            framedBookCard(theme: theme, layout: layout)
        }
    }

    // MARK: - Full-Bleed Cinematic Poster Card
    private func fullBleedPosterCard(theme: QuoteCardTheme) -> some View {
        ZStack {
            // Full-bleed Cover Image
            BookCoverView(
                book: book,
                width: nil,
                height: nil,
                cornerRadius: 0,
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

    // MARK: - Framed Literary Book Card
    private func framedBookCard(theme: QuoteCardTheme, layout: BookCardLayoutStyle) -> some View {
        ZStack {
            LinearGradient(
                colors: theme.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Elegant subtle vignette overlay
            RadialGradient(
                colors: [Color.clear, Color.black.opacity(theme.isLight ? 0.04 : 0.2)],
                center: .center,
                startRadius: 100,
                endRadius: 260
            )

            VStack(spacing: layout == .compact ? 12 : 14) {
                // Header badge
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: book.status.icon)
                        Text(book.status.localizedKey)
                    }
                    .font(.caption2.bold())
                    .foregroundStyle(theme.badgeForeground)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(theme.badgeBackground)
                    .clipShape(Capsule())

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: layout.icon)
                        Text(layout.rawValue)
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(theme.secondaryTextColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.badgeBackground)
                    .clipShape(Capsule())
                }

                Spacer(minLength: 0)

                if layout == .standard {
                    // Standard / Classic Layout: Balanced cover with full details
                    BookCoverView(
                        book: book,
                        width: 122,
                        height: 182,
                        cornerRadius: 8,
                        shadowRadius: 18,
                        shadowY: 8
                    )

                    VStack(spacing: 5) {
                        Text(book.title)
                            .font(.system(size: 20, weight: .bold, design: .serif))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.textColor)
                            .lineLimit(2)
                            .padding(.horizontal, 4)

                        if !book.authors.isEmpty {
                            Text(book.authors.joined(separator: ", "))
                                .font(.system(size: 13, weight: .medium, design: .serif))
                                .foregroundStyle(theme.secondaryTextColor)
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                        }

                        if let rating = book.rating, rating > 0 {
                            StarRatingDisplayView(
                                rating: rating,
                                font: .caption2,
                                unselectedColor: theme.secondaryTextColor.opacity(0.3)
                            )
                            .padding(.top, 2)
                        } else if let pages = book.pageCount, pages > 0 {
                            Text("\(pages) sayfa")
                                .font(.caption2)
                                .foregroundStyle(theme.secondaryTextColor)
                                .padding(.top, 2)
                        }
                    }
                } else {
                    // Compact Layout: Smaller cover, expanded metadata chips
                    HStack(spacing: 16) {
                        BookCoverView(
                            book: book,
                            width: 84,
                            height: 126,
                            cornerRadius: 6,
                            shadowRadius: 10,
                            shadowY: 4
                        )

                        VStack(alignment: .leading, spacing: 6) {
                            Text(book.title)
                                .font(.system(size: 16, weight: .bold, design: .serif))
                                .foregroundStyle(theme.textColor)
                                .lineLimit(2)

                            if !book.authors.isEmpty {
                                Text(book.authors.joined(separator: ", "))
                                    .font(.system(size: 12, weight: .medium, design: .serif))
                                    .foregroundStyle(theme.secondaryTextColor)
                                    .lineLimit(1)
                            }

                            if let pages = book.pageCount, pages > 0 {
                                HStack(spacing: 4) {
                                    Image(systemName: "book.pages")
                                    Text("\(pages) sayfa")
                                }
                                .font(.caption2)
                                .foregroundStyle(theme.secondaryTextColor)
                            }

                            if let rating = book.rating, rating > 0 {
                                HStack(spacing: 3) {
                                    Image(systemName: "star.fill")
                                        .foregroundStyle(.orange)
                                    Text("\(rating)/5")
                                        .font(.caption2.bold())
                                        .foregroundStyle(theme.textColor)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                }

                Spacer(minLength: 0)

                // Footer branding
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(profileName.isEmpty ? "Kitaplarım" : profileName)
                            .font(.system(size: 10, weight: .bold, design: .serif))
                            .foregroundStyle(theme.secondaryTextColor)
                        Text("kitaplarim.app")
                            .font(.system(size: 8))
                            .foregroundStyle(theme.secondaryTextColor.opacity(0.6))
                    }
                    Spacer()
                    Image(systemName: "books.vertical.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(theme.secondaryTextColor)
                }
            }
            .padding(20)
        }
    }

    @MainActor
    private func renderCardToImage(theme: QuoteCardTheme) -> UIImage? {
        ShareCardHelper.render(
            content: bookCardRenderView(for: theme, layout: layoutStyle)
                .frame(width: 360, height: 540)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        )
    }
}

private struct PlainCardPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}
