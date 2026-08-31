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

    @State private var selectedTheme: QuoteCardTheme = .midnight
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
                            bookCardRenderView(for: theme)
                                .frame(maxWidth: 330, maxHeight: 490)
                                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                                .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)
                                .tag(theme)
                                .padding(.vertical, 4)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .always))
                    .frame(height: 510)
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

                    // Action Buttons
                    VStack(spacing: 10) {
                        if let image = renderCardToImage(theme: selectedTheme) {
                            ShareLink(
                                item: Image(uiImage: image),
                                preview: SharePreview(book.title, image: Image(uiImage: image))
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

                        // Deep link text share
                        ShareLink(item: shareText) {
                            HStack {
                                Image(systemName: "link")
                                Text("Bağlantıyı Paylaş")
                            }
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                        }
                        .buttonStyle(.bordered)
                        .tint(.indigo)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)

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

    // MARK: - Visual Book Card
    private func bookCardRenderView(for theme: QuoteCardTheme) -> some View {
        ZStack {
            LinearGradient(
                colors: theme.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Background glows
            Circle()
                .fill(theme.accentColor.opacity(0.18))
                .blur(radius: 40)
                .offset(x: 100, y: -120)

            Circle()
                .fill(theme.accentColor.opacity(0.12))
                .blur(radius: 50)
                .offset(x: -90, y: 140)

            VStack(spacing: 14) {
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
                    width: 116,
                    height: 174,
                    cornerRadius: 8,
                    shadowRadius: 14,
                    shadowY: 6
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
                        .padding(.top, 2)
                    }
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
        let view = bookCardRenderView(for: theme)
            .frame(width: 360, height: 540)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
