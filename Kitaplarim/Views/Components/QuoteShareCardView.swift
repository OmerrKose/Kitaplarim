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

    @State private var selectedTheme: QuoteCardTheme = .midnight
    @State private var renderedImage: UIImage? = nil
    @State private var toast: ToastMessage? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {

                // Preview Box
                cardRenderView
                    .frame(maxWidth: 320, maxHeight: 460)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)
                    .padding(.top, 12)

                // Theme Presets Selector
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tema Seçin")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(QuoteCardTheme.allCases) { theme in
                                Button {
                                    withAnimation(.spring(response: 0.3)) {
                                        selectedTheme = theme
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(LinearGradient(colors: theme.gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 14, height: 14)
                                        Text(theme.rawValue)
                                            .font(.caption.bold())
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(selectedTheme == theme ? Color.indigo : Color(.secondarySystemGroupedBackground))
                                    .foregroundStyle(selectedTheme == theme ? .white : .primary)
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule().stroke(selectedTheme == theme ? Color.clear : Color(.separator), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                Spacer()

                // Actions
                VStack(spacing: 10) {
                    if let image = renderCardToImage() {
                        ShareLink(
                            item: Image(uiImage: image),
                            preview: SharePreview("“\(quote.text)” - \(book.title)", image: Image(uiImage: image))
                        ) {
                            HStack {
                                Image(systemName: "square.and.arrow.up")
                                Text("Hikayede Paylaş / Gönder")
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.indigo)

                        Button {
                            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                            toast = ToastMessage(message: "Görsel Galeriye Kaydedildi!", type: .success)
                        } label: {
                            HStack {
                                Image(systemName: "arrow.down.to.line")
                                Text("Fotoğraflara Kaydet")
                            }
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)
                        .tint(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Alıntı Kartı Oluştur")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .toast($toast)
            .logViewAppearance("QuoteShareSheet")
        }
    }

    // MARK: - Visual Card View
    private var cardRenderView: some View {
        ZStack {
            // Background Gradient
            LinearGradient(
                colors: selectedTheme.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Subtle glow circles
            Circle()
                .fill(selectedTheme.accentColor.opacity(0.18))
                .blur(radius: 40)
                .offset(x: 100, y: -120)

            Circle()
                .fill(selectedTheme.accentColor.opacity(0.12))
                .blur(radius: 50)
                .offset(x: -90, y: 140)

            VStack(alignment: .leading, spacing: 14) {
                // Header (Quotes Icon + Page Pill)
                HStack(alignment: .top) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(selectedTheme.accentColor.opacity(0.7))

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

                // Footer branding
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "books.vertical.fill")
                            .font(.system(size: 9))
                        Text("Kitaplarım")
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
    private func renderCardToImage() -> UIImage? {
        let view = cardRenderView
            .frame(width: 360, height: 540)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
