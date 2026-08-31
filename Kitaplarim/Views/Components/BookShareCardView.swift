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

    @State private var selectedTheme: QuoteCardTheme = .midnight
    @State private var toast: ToastMessage? = nil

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
        text += "\n\n📲 Kitaplarım uygulamasında görüntüle: \(deepLinkURLText)"
        return text
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {

                    // Preview Render Card
                    bookCardRenderView
                        .frame(maxWidth: 320, maxHeight: 480)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)
                        .padding(.top, 12)

                    // Theme Presets Selector
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Kart Teması")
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

                    // Action Buttons
                    VStack(spacing: 10) {
                        if let image = renderCardToImage() {
                            ShareLink(
                                item: Image(uiImage: image),
                                preview: SharePreview(book.title, image: Image(uiImage: image))
                            ) {
                                HStack {
                                    Image(systemName: "sparkles.rectangle.stack")
                                    Text("Hikayede Paylaş (Instagram / WhatsApp)")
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
                                    Text("Görseli Fotoğraflara Kaydet")
                                }
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                            }
                            .buttonStyle(.bordered)
                            .tint(.secondary)
                        }

                        // Deep link text share
                        ShareLink(item: shareText) {
                            HStack {
                                Image(systemName: "link")
                                Text("Uygulama Bağlantısı & Metin Olarak Paylaş")
                            }
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)
                        .tint(.indigo)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)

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
            .logViewAppearance("BookShareSheet")
        }
    }

    // MARK: - Visual Book Card
    private var bookCardRenderView: some View {
        ZStack {
            LinearGradient(
                colors: selectedTheme.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Background glows
            Circle()
                .fill(selectedTheme.accentColor.opacity(0.18))
                .blur(radius: 40)
                .offset(x: 100, y: -120)

            Circle()
                .fill(selectedTheme.accentColor.opacity(0.12))
                .blur(radius: 50)
                .offset(x: -90, y: 140)

            VStack(spacing: 16) {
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

                // Book Cover
                BookCoverView(
                    book: book,
                    width: 120,
                    height: 180,
                    cornerRadius: 8,
                    shadowRadius: 16,
                    shadowY: 8
                )

                // Title & Author
                VStack(spacing: 4) {
                    Text(book.title)
                        .font(.title3.bold())
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .lineLimit(2)

                    if !book.authors.isEmpty {
                        Text(book.authors.joined(separator: ", "))
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                    }

                    if let rating = book.rating, rating > 0 {
                        HStack(spacing: 4) {
                            ForEach(1...5, id: \.self) { star in
                                Image(systemName: star <= rating ? "star.fill" : "star")
                                    .font(.caption)
                                    .foregroundStyle(star <= rating ? Color.orange : Color.white.opacity(0.3))
                            }
                        }
                        .padding(.top, 4)
                    }
                }

                Spacer(minLength: 0)

                // Footer branding & Deep link badge
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Kitaplarım Kütüphanesi")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white.opacity(0.6))
                        Text(deepLinkURLText)
                            .font(.system(size: 8))
                            .foregroundStyle(.white.opacity(0.4))
                    }
                    Spacer()
                    Image(systemName: "books.vertical.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .padding(22)
        }
    }

    @MainActor
    private func renderCardToImage() -> UIImage? {
        let view = bookCardRenderView
            .frame(width: 360, height: 540)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
