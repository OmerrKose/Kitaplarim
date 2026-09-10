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
            VStack(spacing: 8) {
                // Layout Style Segmented Control
                Picker("Kart Tasarımı", selection: $layoutStyle) {
                    ForEach(BookCardLayoutStyle.allCases) { style in
                        Label(style.rawValue, systemImage: style.icon).tag(style)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.top, 8)

                // Swipeable Card Carousel
                TabView(selection: $selectedTheme) {
                    ForEach(QuoteCardTheme.allCases) { theme in
                        bookCardRenderView(for: theme, layout: layoutStyle)
                            .frame(maxWidth: 320, maxHeight: 460)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .stroke(theme.isLight ? Color.black.opacity(0.08) : Color.white.opacity(0.12), lineWidth: 1)
                            )
                            .shadow(color: theme.isLight ? Color.black.opacity(0.12) : Color.black.opacity(0.3), radius: 20, x: 0, y: 10)
                            .tag(theme)
                            .padding(.vertical, 6)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(maxHeight: .infinity)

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
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(theme.gradientColors.first ?? .black)
                                        .frame(width: 10, height: 10)
                                        .overlay(Circle().stroke(Color.primary.opacity(0.2), lineWidth: 0.5))
                                    Text(theme.rawValue)
                                        .font(AppTypography.captionSmall.bold())
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(isSelected ? AppColors.primary : AppColors.card)
                                .foregroundStyle(isSelected ? .white : AppColors.textPrimary)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule().stroke(isSelected ? Color.clear : AppColors.separator.opacity(0.4), lineWidth: 0.5)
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
                    image: renderCardToImage(theme: selectedTheme),
                    previewTitle: book.title,
                    shareDeepLinkText: shareText,
                    toast: $toast,
                    showPhotoDeniedAlert: $showPhotoDeniedAlert
                )
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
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

    // MARK: - Visual Book Card with Layout Variations
    private func bookCardRenderView(for theme: QuoteCardTheme, layout: BookCardLayoutStyle) -> some View {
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
            VStack(spacing: layout == .poster ? 10 : (layout == .compact ? 12 : 14)) {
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
                }

                Spacer(minLength: 0)

                switch layout {
                case .standard:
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
                            HStack(spacing: 3) {
                                ForEach(1...5, id: \.self) { star in
                                    Image(systemName: star <= rating ? "star.fill" : "star")
                                        .font(.caption2)
                                        .foregroundStyle(star <= rating ? Color.orange : theme.secondaryTextColor.opacity(0.3))
                                }
                            }
                            .padding(.top, 2)
                        } else if let pages = book.pageCount, pages > 0 {
                            Text("\(pages) sayfa")
                                .font(.caption2)
                                .foregroundStyle(theme.secondaryTextColor)
                                .padding(.top, 2)
                        }
                    }

                case .poster:
                    // Poster Layout: Huge Hero Cover Dominating the Card
                    BookCoverView(
                        book: book,
                        width: 168,
                        height: 248,
                        cornerRadius: 12,
                        shadowRadius: 18,
                        shadowY: 8
                    )

                    VStack(spacing: 3) {
                        Text(book.title)
                            .font(.system(size: 17, weight: .bold, design: .serif))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.textColor)
                            .lineLimit(1)
                            .padding(.horizontal, 6)

                        if !book.authors.isEmpty {
                            Text(book.authors.joined(separator: ", "))
                                .font(.system(size: 12, weight: .medium, design: .serif))
                                .foregroundStyle(theme.secondaryTextColor)
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                        }
                    }

                case .compact:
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

                // Footer branding & Deep link badge with dynamic profile name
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
