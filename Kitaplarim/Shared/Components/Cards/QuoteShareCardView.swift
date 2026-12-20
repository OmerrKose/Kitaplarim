//
//  QuoteShareCardView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

// MARK: - Quote Share Sheet
struct QuoteShareSheet: View {
    let quote: BookQuote
    let book: Book
    @Environment(\.dismiss) private var dismiss
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"

    @State private var selectedTheme: ShareCardTheme = .midnight
    @State private var toast: ToastMessage? = nil
    @State private var showPhotoDeniedAlert = false
    @State private var themeBannerText: String? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {

                // Floating animated theme banner
                ZStack {
                    if let banner = themeBannerText {
                        HStack(spacing: 6) {
                            Image(systemName: "paintpalette.fill")
                            Text(banner)
                        }
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.75))
                        .clipShape(Capsule())
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .frame(height: 24)
                .animation(AppAnimation.springSnappy, value: themeBannerText)

                // Swipeable Card Carousel (Instagram Stories Style)
                TabView(selection: $selectedTheme) {
                    ForEach(ShareCardTheme.allCases) { theme in
                        cardRenderView(for: theme)
                            .frame(maxWidth: 330, maxHeight: 480)
                            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous)) // share card export frame
                            .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)
                            .tag(theme)
                            .padding(.vertical, 4)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .frame(height: 500)
                .onChange(of: selectedTheme) { _, newTheme in
                    HapticManager.selection()
                    withAnimation(AppAnimation.springSnappy) {
                        themeBannerText = "Tema: \(newTheme.rawValue)"
                    }
                    Task {
                        try? await Task.sleep(for: .milliseconds(1400))
                        await MainActor.run {
                            withAnimation(AppAnimation.easeOut) {
                                if themeBannerText == "Tema: \(newTheme.rawValue)" {
                                    themeBannerText = nil
                                }
                            }
                        }
                    }
                }

                Spacer()

                // Actions
                ShareCardActionButtons(
                    previewTitle: "“\(quote.text)” - \(book.title)",
                    toast: $toast,
                    showPhotoDeniedAlert: $showPhotoDeniedAlert,
                    onRenderImage: {
                        renderCardToImage(theme: selectedTheme)
                    }
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

            }
            .background(AppColors.groupedBackground)
            .navigationTitle("Alıntıyı Paylaş")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .toast($toast)
            .photoPermissionAlert(isPresented: $showPhotoDeniedAlert)
            .logViewAppearance("QuoteShareSheet")
        }
    }

    // MARK: - Visual Card View
    private func cardRenderView(for theme: ShareCardTheme) -> some View {
        ZStack {
            // Background Gradient
            LinearGradient(
                colors: theme.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Subtle glow circles
            Circle()
                .fill(theme.accentColor.opacity(0.18))
                .blur(radius: 40)
                .offset(x: 100, y: -120)

            Circle()
                .fill(theme.accentColor.opacity(0.12))
                .blur(radius: 50)
                .offset(x: -90, y: 140)

            VStack(alignment: .leading, spacing: 14) {
                // Header (Quotes Icon + Page Pill)
                HStack(alignment: .top) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(theme.accentColor.opacity(0.8))

                    Spacer()

                    if let page = quote.pageNumber, page > 0 {
                        Text("Sayfa \(page)")
                            .font(.caption2.bold())
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.15))
                            .clipShape(Capsule())
                    }
                }

                Spacer(minLength: 0)

                // Quote Text
                Text("“\(quote.text)”")
                    .font(.system(size: quote.text.count > 160 ? 15 : 18, weight: .medium, design: .serif))
                    .italic()
                    .lineSpacing(6)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 0)

                // Book Metadata + Mini Cover
                HStack(spacing: 12) {
                    BookCoverView(
                        book: book,
                        width: 44,
                        height: 64,
                        cornerRadius: AppRadius.cover,
                        shadowRadius: 6
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(book.title)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .lineLimit(2)

                        if !book.authors.isEmpty {
                            Text(book.authors.joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.75))
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 0)
                }

                // Footer branding with dynamic profile name
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "books.vertical.fill")
                            .font(.system(size: 9))
                        Text(profileName.isEmpty ? "Kitaplarım" : profileName)
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(.white.opacity(0.5))
                }
            }
            .padding(22)
        }
    }

    // MARK: - Image Renderer
    @MainActor
    private func renderCardToImage(theme: ShareCardTheme) -> UIImage? {
        ShareCardHelper.render(
            content: cardRenderView(for: theme)
                .frame(width: 360, height: 540)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous)) // share card export frame
        )
    }
}
