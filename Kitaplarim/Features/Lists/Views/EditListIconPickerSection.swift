//
//  EditListIconPickerSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct EditListIconPickerSection: View {
    @Binding var symbolName: String
    @Binding var symbolColor: Color
    @Binding var selectedColorName: String
    @Binding var isIconGridExpanded: Bool

    // Curated color palette for icons
    private let iconColors: [(name: String, color: Color)] = [
        ("Indigo",  .indigo),
        ("Blue",    .blue),
        ("Purple",  .purple),
        ("Pink",    .pink),
        ("Red",     .red),
        ("Orange",  .orange),
        ("Yellow",  .yellow),
        ("Green",   .green),
        ("Mint",    .mint),
        ("Teal",    .teal),
        ("Cyan",    .cyan),
        ("Brown",   .brown),
    ]

    private let availableSymbols: [(category: String, symbols: [String])] = [
        ("Reading", [
            "book.fill", "book.closed.fill", "books.vertical.fill", "book.pages.fill",
            "bookmark.fill", "text.book.closed.fill", "magazine.fill", "newspaper.fill"
        ]),
        ("Feelings", [
            "heart.fill", "star.fill", "flame.fill", "bolt.fill",
            "sun.max.fill", "moon.fill", "sparkles", "wand.and.stars"
        ]),
        ("Categories", [
            "graduationcap.fill", "brain.fill", "lightbulb.fill", "map.fill",
            "globe.europe.africa.fill", "camera.fill", "music.note", "film.fill"
        ]),
        ("Lists & Tasks", [
            "list.bullet.circle.fill", "checklist", "tray.full.fill", "folder.fill",
            "archivebox.fill", "doc.fill", "pin.fill", "flag.fill"
        ]),
        ("People & Life", [
            "person.fill", "person.2.fill", "figure.walk", "house.fill",
            "gift.fill", "trophy.fill", "medal.fill", "rosette"
        ]),
        ("Nature & More", [
            "leaf.fill", "tree.fill", "hare.fill", "tortoise.fill",
            "pawprint.fill", "cloud.fill", "drop.fill", "snowflake"
        ])
    ]

    var body: some View {
        // Icon Grid (collapsible, only in icon mode)
        Section {
            // Header tap to expand/collapse
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    isIconGridExpanded.toggle()
                }
            } label: {
                HStack {
                    Image(systemName: symbolName)
                        .foregroundStyle(symbolColor)
                        .frame(width: 28)
                    Text("Simge Değiştir")
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: isIconGridExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
            }

            if isIconGridExpanded {
                ForEach(availableSymbols, id: \.category) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(group.category)
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                            .padding(.top, 6)

                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible()), count: 6),
                            spacing: 10
                        ) {
                            ForEach(group.symbols, id: \.self) { symbol in
                                iconCell(symbol)
                            }
                        }
                    }
                }
            }
        } header: {
            Text("Simge")
        }

        // Icon color picker
        Section("Simge Rengi") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(iconColors, id: \.name) { item in
                        Button {
                            withAnimation(.spring(response: 0.2)) {
                                symbolColor = item.color
                                selectedColorName = item.name
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(item.color)
                                    .frame(width: 32, height: 32)
                                if selectedColorName == item.name {
                                    Image(systemName: "checkmark")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                            .shadow(color: item.color.opacity(0.4), radius: 3)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 6)
            }
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
        }
    }

    private func iconCell(_ symbol: String) -> some View {
        let isSelected = symbolName == symbol
        return Button {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.65)) {
                symbolName = symbol
                // Auto-collapse after picking
                if isIconGridExpanded {
                    withAnimation(.spring(response: 0.35)) {
                        isIconGridExpanded = false
                    }
                }
            }
        } label: {
            Image(systemName: symbol)
                .font(.title2)
                .frame(width: 44, height: 44)
                .foregroundStyle(isSelected ? .white : symbolColor)
                .background(isSelected ? symbolColor : symbolColor.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                        .stroke(symbolColor.opacity(isSelected ? 0 : 0.2), lineWidth: 1)
                )
                .scaleEffect(isSelected ? 1.1 : 1.0)
        }
        .buttonStyle(.plain)
    }
}
