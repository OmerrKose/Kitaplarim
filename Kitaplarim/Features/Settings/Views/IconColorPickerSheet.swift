//
//  IconColorPickerSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

// MARK: - Icon & Color Picker Sheet for Profile Customization
struct IconColorPickerSheet: View {
    @Binding var iconName: String
    @Binding var colorName: String
    @Environment(\.dismiss) private var dismiss

    private let icons = [
        "books.vertical.fill", "book.fill", "bookmark.fill", "star.fill",
        "heart.fill", "flame.fill", "moon.stars.fill", "globe",
        "pencil", "scroll.fill", "bag.fill", "person.fill"
    ]

    private let colors: [(name: String, color: Color)] = [
        ("library", AppColors.primaryFill), ("brass", AppColors.brass), ("indigo", .indigo), ("purple", .purple), ("blue", .blue),
        ("teal", .teal), ("green", .green), ("orange", .orange),
        ("red", .red), ("pink", .pink), ("brown", .brown), ("gray", .gray)
    ]

    var body: some View {
        NavigationStack {
            Form {
                Group {
                // Preview
                Section {
                    HStack {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [Color.named(colorName) ?? .indigo,
                                             (Color.named(colorName) ?? .indigo).opacity(0.6)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 80, height: 80)
                            Image(systemName: iconName)
                                .font(.system(size: 34, weight: .medium))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                    .padding(.vertical, 8)
                }

                // Icon picker
                Section("Simge") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                iconName = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title2)
                                    .foregroundStyle(iconName == icon ? (Color.named(colorName) ?? .indigo) : .primary)
                                    .frame(width: 40, height: 40)
                                    .background(iconName == icon ? (Color.named(colorName) ?? .indigo).opacity(0.15) : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Color picker
                Section("Renk") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(colors, id: \.name) { item in
                            Button {
                                colorName = item.name
                            } label: {
                                Circle()
                                    .fill(item.color)
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Circle().stroke(Color.primary, lineWidth: colorName == item.name ? 3 : 0)
                                            .padding(2)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                }
                // Warm card rows instead of the cool system gray.
                .listRowBackground(AppColors.card)
            }
            .paperListBackground()
            .navigationTitle("İkon & Renk")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tamam") { dismiss() }
                }
            }
            .logViewAppearance("IconColorPickerSheet")
        }
    }
}
