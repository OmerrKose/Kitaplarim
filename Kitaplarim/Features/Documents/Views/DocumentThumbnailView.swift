//
//  DocumentThumbnailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import SwiftUI

struct DocumentThumbnailView: View {
    let document: ReaderDocument
    var size = CGSize(width: 48, height: 64)

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                AppColors.secondarySurface
                Image(systemName: document.format == .pdf ? "doc.richtext" : "doc.plaintext")
                    .font(.system(size: size.width * 0.4))
                    .foregroundStyle(AppColors.primary.opacity(0.7))
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.thumbnail, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.thumbnail, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 0.5)
        )
        .task(id: document.id) {
            guard document.format == .pdf else { return }
            let provider = DocumentThumbnailProvider.shared
            image = provider.cachedThumbnail(for: document.id)
            if image == nil {
                image = await provider.thumbnail(for: document.id, fileURL: document.fileURL, size: size)
            }
        }
        .accessibilityHidden(true)
    }
}
