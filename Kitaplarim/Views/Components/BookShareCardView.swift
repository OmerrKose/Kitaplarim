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

    @State private var selectedTheme: QuoteCardTheme = .midnight
    @State private var layoutStyle: BookCardLayoutStyle = .standard
    @State private var toast: ToastMessage? = nil
    @State private var showPhotoDeniedAlert = false
    @State private var themeBannerText: String? = nil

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
            ScrollView {
                VStack(spacing: 14) {

                    // Floating animated theme banner
                    ZStack {
                        if let banner = themeBannerText {
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles")
                                Text(banner)
                            }
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.8))
                            .clipShape(Capsule())
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                    }
                    .frame(height: 24)
                    .animation(.spring(response: 0.3), value: themeBannerText)

                    // Variation Selector Chips (Instagram Style)
                    HStack(spacing: 8) {
                        ForEach(BookCardLayoutStyle.allCases) { style in
                            Button {
                                HapticManager.selection()
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                    layoutStyle = style
                                    showBanner(text: "Stil: \(style.rawValue)")
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: style.icon)
                                    Text(style.rawValue)
                                }
                                .font(.caption.bold())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(layoutStyle == style ? Color.indigo : Color(.tertiarySystemFill))
                                .foregroundStyle(layoutStyle == style ? .white : .primary)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Swipeable Card Carousel (Instagram Stories Style)
                    TabView(selection: $selectedTheme) {
                        ForEach(QuoteCardTheme.allCases) { theme in
                            bookCardRenderView(for: theme, layout: layoutStyle)
                                .frame(maxWidth: 330, maxHeight: 490)
                                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                                .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    cycleLayoutStyle()
                                }
                                .tag(theme)
                                .padding(.vertical, 4)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .always))
                    .frame(height: 505)
                    .onChange(of: selectedTheme) { _, newTheme in
                        HapticManager.selection()
                        showBanner(text: "Tema: \(newTheme.rawValue)")
                    }

                    Text("Karta dokunarak da kapak stilini değiştirebilirsiniz.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.top, -6)

                    // Horizontal Action Buttons
                    ShareCardActionButtons(
                        image: renderCardToImage(theme: selectedTheme),
                        previewTitle: book.title,
                        shareDeepLinkText: shareText,
                        toast: $toast,
                        showPhotoDeniedAlert: $showPhotoDeniedAlert
                    )
                    .padding(.horizontal, 20)
                    .padding(.vertical, 4)

                }
            }
            .background(Color(.systemGroupedBackground))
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

    private func cycleLayoutStyle() {
        HapticManager.selection()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            let all = BookCardLayoutStyle.allCases
            if let idx = all.firstIndex(of: layoutStyle) {
                layoutStyle = all[(idx + 1) % all.count]
            }
            showBanner(text: "Stil: \(layoutStyle.rawValue)")
        }
    }

    private func showBanner(text: String) {
        withAnimation(.spring(response: 0.3)) {
            themeBannerText = text
        }
        Task {
            try? await Task.sleep(for: .milliseconds(1400))
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.3)) {
                    if themeBannerText == text {
                        themeBannerText = nil
                    }
                }
            }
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

            // Background ambient glows
            Circle()
                .fill(theme.accentColor.opacity(0.18))
                .blur(radius: 40)
                .offset(x: 100, y: -120)

            Circle()
                .fill(theme.accentColor.opacity(0.12))
                .blur(radius: 50)
                .offset(x: -90, y: 140)

            VStack(spacing: layout == .poster ? 10 : (layout == .compact ? 12 : 14)) {
                // Header badge
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: book.status.icon)
                        Text(book.status.localizedKey)
                    }
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.15))
                    .clipShape(Capsule())

                    Spacer()

                    if let genre = book.genre ?? book.categories?.first {
                        Text(genre)
                            .font(.caption2.bold())
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }

                Spacer(minLength: 0)

                switch layout {
                case .standard:
                    // Standard / Classic Layout: Balanced cover with full details
                    BookCoverView(
                        book: book,
                        width: 118,
                        height: 176,
                        cornerRadius: 8,
                        shadowRadius: 14,
                        shadowY: 6
                    )

                    VStack(spacing: 4) {
                        Text(book.title)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white)
                            .lineLimit(2)

                        if !book.authors.isEmpty {
                            Text(book.authors.joined(separator: ", "))
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.85))
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                        }

                        if let rating = book.rating, rating > 0 {
                            HStack(spacing: 4) {
                                ForEach(1...5, id: \.self) { star in
                                    Image(systemName: star <= rating ? "star.fill" : "star")
                                        .font(.caption)
                                        .foregroundStyle(star <= rating ? Color.orange : Color.white.opacity(0.3))
                                }
                            }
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
                            .font(.headline.bold())
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        if !book.authors.isEmpty {
                            Text(book.authors.joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.8))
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
                                .font(.headline.bold())
                                .foregroundStyle(.white)
                                .lineLimit(2)

                            if !book.authors.isEmpty {
                                Text(book.authors.joined(separator: ", "))
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.85))
                                    .lineLimit(1)
                            }

                            if let pages = book.pageCount, pages > 0 {
                                HStack(spacing: 4) {
                                    Image(systemName: "book.pages")
                                    Text("\(pages) sayfa")
                                }
                                .font(.caption2.bold())
                                .foregroundStyle(.white.opacity(0.8))
                            }

                            if let rating = book.rating, rating > 0 {
                                HStack(spacing: 3) {
                                    Image(systemName: "star.fill")
                                        .foregroundStyle(.orange)
                                    Text("\(rating)/5")
                                        .foregroundStyle(.white)
                                }
                                .font(.caption2.bold())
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
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.7))
                        Text("kitaplarim.app")
                            .font(.system(size: 8))
                            .foregroundStyle(.white.opacity(0.4))
                    }
                    Spacer()
                    Image(systemName: "books.vertical.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.5))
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
