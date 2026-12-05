//
//  EditListCoverSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import PhotosUI

enum ListCoverMode: String, CaseIterable {
    case icon  = "Simge"
    case photo = "Fotoğraf"
}

struct EditListCoverSection: View {
    @Binding var coverMode: ListCoverMode
    @Binding var coverImageData: Data?
    @Binding var selectedPhoto: PhotosPickerItem?
    let symbolName: String
    let symbolColor: Color

    var body: some View {
        Section {
            VStack(spacing: 16) {
                coverPreview

                Picker("Kapat Türü", selection: $coverMode) {
                    ForEach(ListCoverMode.allCases, id: \.self) { mode in
                        Label(mode.rawValue,
                              systemImage: mode == .icon ? "square.grid.2x2" : "photo")
                            .tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                if coverMode == .photo {
                    photoPickerRow
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    // MARK: - Cover Preview

    @ViewBuilder
    private var coverPreview: some View {
        ZStack {
            if coverMode == .photo, let data = coverImageData, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable().aspectRatio(contentMode: .fill)
                    .frame(width: 120, height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                    .shadow(radius: 6)
            } else {
                RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                    .fill(symbolColor.opacity(0.15))
                    .frame(width: 120, height: 120)
                    .shadow(radius: 4)
                    .overlay {
                        Image(systemName: symbolName)
                            .font(.system(size: 52))
                            .foregroundStyle(symbolColor)
                    }
            }
        }
    }

    @ViewBuilder
    private var photoPickerRow: some View {
        HStack(spacing: 12) {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                Label(coverImageData == nil ? "Fotoğraflardan Seç" : "Fotoğrafı Değiştir",
                      systemImage: "photo.on.rectangle.angled")
            }
            .buttonStyle(.bordered)

            if coverImageData != nil {
                Button(role: .destructive) {
                    withAnimation {
                        coverImageData = nil
                        selectedPhoto = nil
                    }
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.bordered)
            }
        }
    }
}
