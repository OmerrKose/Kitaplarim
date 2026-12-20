//
//  LibraryShelfStripView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.12.2026.
//

import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

/// Horizontal bookshelf strip of tactile book spines (T-29 "Cilt ve raf", Step 41).
struct LibraryShelfStripView: View {
    let books: [Book]
    let onSelectBook: (Book) -> Void
    let onEditBook: (Book) -> Void
    let onDeleteBook: (Book) -> Void

    var body: some View {
        if !books.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .bottom, spacing: 3) {
                        ForEach(books) { book in
                            ShelfSpineView(
                                book: book,
                                onTap: { onSelectBook(book) },
                                onEdit: { onEditBook(book) },
                                onDelete: { onDeleteBook(book) }
                            )
                        }
                    }
                    .padding(.top, 6)

                    // 2 pt shelf ledge line strictly beneath the spines (scrolls with content, N3)
                    Rectangle()
                        .fill(AppColors.textPrimary)
                        .frame(height: 2)
                }
                .padding(.horizontal, AppSpacing.md)
            }
        }
    }
}

private enum ShelfSpineColorCache {
    private nonisolated(unsafe) static let cache = NSCache<NSString, UIColor>()
    private nonisolated static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    /// Computes a brightness-clamped (0.15...0.55) average cover color off the main thread once per cover (T-29 A5).
    nonisolated static func averageColor(bookId: UUID, coverData: Data) -> UIColor? {
        let key = "\(bookId.uuidString)_\(coverData.count)" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        guard let uiImage = UIImage(data: coverData),
              uiImage.isValidCoverImage,
              let ciImage = CIImage(image: uiImage) else {
            return nil
        }

        let filter = CIFilter.areaAverage()
        filter.inputImage = ciImage
        filter.extent = ciImage.extent
        guard let outputImage = filter.outputImage else { return nil }

        var pixel = [UInt8](repeating: 0, count: 4)
        ciContext.render(
            outputImage,
            toBitmap: &pixel,
            rowBytes: 4,
            bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
            format: .RGBA8,
            colorSpace: CGColorSpaceCreateDeviceRGB()
        )

        let raw = UIColor(
            red: CGFloat(pixel[0]) / 255.0,
            green: CGFloat(pixel[1]) / 255.0,
            blue: CGFloat(pixel[2]) / 255.0,
            alpha: 1.0
        )

        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 1
        guard raw.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha) else {
            return nil
        }

        // Clamp brightness to 0.15...0.55 so gold-foil brass lettering stays readable
        let clampedBrightness = min(0.55, max(0.15, brightness))
        let adjusted = UIColor(hue: hue, saturation: saturation, brightness: clampedBrightness, alpha: 1.0)
        cache.setObject(adjusted, forKey: key)
        return adjusted
    }
}

private struct ShelfSpineView: View {
    let book: Book
    let onTap: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var coverSpineColor: Color? = nil

    private var spineWidth: CGFloat {
        let pages = CGFloat(book.pageCount ?? 240)
        return min(34, max(18, (pages / 10.0).rounded()))
    }

    private var spineHeight: CGFloat {
        let tiers: [CGFloat] = [120, 130, 140]
        let hash = book.title.utf8.reduce(0) { ($0 &* 31) &+ Int($1) }
        return tiers[abs(hash) % tiers.count]
    }

    private var spineColor: Color {
        coverSpineColor ?? BookCoverView.clothColor(for: book.title)
    }

    private var accessibilityText: String {
        if let author = book.authors.first, !author.isEmpty {
            return "\(book.title), \(author)"
        }
        return book.title
    }

    var body: some View {
        Button(action: onTap) {
            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                .fill(spineColor)
                .frame(width: spineWidth, height: spineHeight)
                .overlay {
                    // Subtle cloth highlight & spine shadow
                    HStack(spacing: 0) {
                        Rectangle()
                            .fill(Color.white.opacity(0.14))
                            .frame(width: 1.5)
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(Color.black.opacity(0.22))
                            .frame(width: 2)
                    }
                }
                .overlay {
                    // Top & bottom gold-foil spine bands
                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(AppColors.brass.opacity(0.65))
                            .frame(height: 1)
                            .padding(.top, 7)
                            .padding(.horizontal, 2)
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(AppColors.brass.opacity(0.65))
                            .frame(height: 1)
                            .padding(.bottom, 7)
                            .padding(.horizontal, 2)
                    }
                }
                .overlay {
                    // Vertical Literata title in gold foil (overlay keeps layout width fixed to spineWidth)
                    Text(book.title)
                        .font(AppTypography.literata(.semiBold, size: spineWidth >= 26 ? 12 : 11))
                        .foregroundStyle(AppColors.brass)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(width: spineHeight - 20, height: spineWidth - 4, alignment: .center)
                        .rotationEffect(.degrees(-90))
                }
                .clipShape(RoundedRectangle(cornerRadius: 2.5, style: .continuous))
        }
        .buttonStyle(ShelfSpineButtonStyle())
        .contextMenu {
            Button {
                onEdit()
            } label: {
                Label("Düzenle", systemImage: "pencil")
            }
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Sil", systemImage: "trash")
            }
        } preview: {
            BookCoverView(book: book, width: 120, height: 180)
                .padding(8)
        }
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("Kitap detayını aç")
        .task(id: book.coverImageData?.count ?? 0) {
            guard let data = book.coverImageData else {
                coverSpineColor = nil
                return
            }
            let bookId = book.id
            let uiColor = await Task.detached(priority: .utility) {
                ShelfSpineColorCache.averageColor(bookId: bookId, coverData: data)
            }.value
            if !Task.isCancelled {
                coverSpineColor = uiColor.map { Color(uiColor: $0) }
            }
        }
    }
}

private struct ShelfSpineButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .offset(y: configuration.isPressed && !reduceMotion ? -4 : 0)
            .animation(
                AppAnimation.adaptive(AppAnimation.press, reduceMotion: reduceMotion),
                value: configuration.isPressed
            )
    }
}
