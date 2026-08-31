//
//  QuoteShareCardView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

// MARK: - Card Theme Preset
enum QuoteCardTheme: String, CaseIterable, Identifiable {
    case midnight = "Gece"
    case sunset = "Gün Batımı"
    case amber = "Sıcak Amber"
    case emerald = "Zümrüt"
    case minimalist = "Minimal"

    var id: String { rawValue }

    var gradientColors: [Color] {
        switch self {
        case .midnight:
            return [Color(hex: "0F172A") ?? .black, Color(hex: "1E1B4B") ?? .indigo, Color(hex: "312E81") ?? .purple]
        case .sunset:
            return [Color(hex: "4C1D95") ?? .purple, Color(hex: "831843") ?? .pink, Color(hex: "9A3412") ?? .orange]
        case .amber:
            return [Color(hex: "451A03") ?? .brown, Color(hex: "78350F") ?? .orange, Color(hex: "92400E") ?? .yellow]
        case .emerald:
            return [Color(hex: "064E3B") ?? .teal, Color(hex: "065F46") ?? .green, Color(hex: "134E4A") ?? .teal]
        case .minimalist:
            return [Color(hex: "18181B") ?? .gray, Color(hex: "27272A") ?? .black]
        }
    }

    var accentColor: Color {
        switch self {
        case .midnight: return .indigo
        case .sunset: return .pink
        case .amber: return .orange
        case .emerald: return .mint
        case .minimalist: return .white
        }
    }
}

// MARK: - Quote Share Sheet
struct QuoteShareSheet: View {
    let quote: BookQuote
    let book: Book
    @Environment(\.dismiss) private var dismiss
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"

    @State private var selectedTheme: QuoteCardTheme = .midnight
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
                .animation(.spring(response: 0.3), value: themeBannerText)

                // Swipeable Card Carousel (Instagram Stories Style)
                TabView(selection: $selectedTheme) {
                    ForEach(QuoteCardTheme.allCases) { theme in
                        cardRenderView(for: theme)
                            .frame(maxWidth: 330, maxHeight: 480)
                            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                            .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)
                            .tag(theme)
                            .padding(.vertical, 4)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .frame(height: 500)
                .onChange(of: selectedTheme) { _, newTheme in
                    HapticManager.selection()
                    withAnimation(.spring(response: 0.3)) {
                        themeBannerText = "Tema: \(newTheme.rawValue)"
                    }
                    Task {
                        try? await Task.sleep(for: .milliseconds(1400))
                        await MainActor.run {
                            withAnimation(.easeOut(duration: 0.3)) {
                                if themeBannerText == "Tema: \(newTheme.rawValue)" {
                                    themeBannerText = nil
                                }
                            }
                        }
                    }
                }

                Spacer()

                // Actions
                VStack(spacing: 10) {
                    if let image = renderCardToImage(theme: selectedTheme) {
                        ShareLink(
                            item: Image(uiImage: image),
                            preview: SharePreview("“\(quote.text)” - \(book.title)", image: Image(uiImage: image))
                        ) {
                            HStack {
                                Image(systemName: "sparkles.rectangle.stack")
                                Text("Hikayede Paylaş")
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.indigo)

                        Button {
                            PhotoPermissionHelper.saveImageToPhotos(image, onPermissionDenied: {
                                showPhotoDeniedAlert = true
                            }) { success, error in
                                if success {
                                    toast = ToastMessage(message: "Görsel Galeriye Kaydedildi!", type: .success)
                                    HapticManager.notification(.success)
                                } else if let err = error {
                                    toast = ToastMessage(message: "Kayıt başarısız: \(err.localizedDescription)", type: .error)
                                }
                            }
                        } label: {
                            HStack {
                                Image(systemName: "arrow.down.to.line")
                                Text("Görseli Kaydet")
                            }
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                        }
                        .buttonStyle(.bordered)
                        .tint(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Alıntıyı Paylaş")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .toast($toast)
            .photoPermissionAlert(isPresented: $showPhotoDeniedAlert)
            .logViewAppearance("QuoteShareSheet")
        }
    }

    // MARK: - Visual Card View
    private func cardRenderView(for theme: QuoteCardTheme) -> some View {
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
                        cornerRadius: 6,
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
    private func renderCardToImage(theme: QuoteCardTheme) -> UIImage? {
        let view = cardRenderView(for: theme)
            .frame(width: 360, height: 540)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
