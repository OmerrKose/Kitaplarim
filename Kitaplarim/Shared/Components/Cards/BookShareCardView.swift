//
//  BookShareCardView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

struct BookShareSheet: View {
    let book: Book
    @Environment(\.dismiss) private var dismiss
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"

    @State private var selectedTheme: ShareCardTheme = .parchment
    @State private var layoutStyle: BookCardLayoutStyle = .standard
    @State private var toast: ToastMessage? = nil
    @State private var showPhotoDeniedAlert = false

    init(book: Book) {
        self.book = book
    }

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

    public var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                // Swipeable Card Carousel with Tap-to-Cycle Layout
                TabView(selection: $selectedTheme) {
                    ForEach(ShareCardTheme.allCases) { theme in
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
                        ForEach(ShareCardTheme.allCases) { theme in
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
    private func bookCardRenderView(for theme: ShareCardTheme, layout: BookCardLayoutStyle) -> some View {
        if layout == .poster {
            PosterBookShareCard(book: book, profileName: profileName)
        } else {
            FramedBookShareCard(book: book, theme: theme, layout: layout, profileName: profileName)
        }
    }

    @MainActor
    private func renderCardToImage(theme: ShareCardTheme) -> UIImage? {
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
