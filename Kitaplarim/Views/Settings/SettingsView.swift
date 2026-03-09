//
//  SettingsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 19.02.2026.
//

import SwiftUI
import SwiftData
import PhotosUI

struct SettingsView: View {
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("profileAvatarBase64") private var profileAvatarBase64: String = ""
    @AppStorage("profileIconName") private var profileIconName: String = "books.vertical.fill"
    @AppStorage("profileIconColor") private var profileIconColorName: String = "indigo"
    @Environment(\.modelContext) private var modelContext
    @Query private var books: [Book]

    @State private var showingDeleteAlert = false
    @State private var showIconPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var isEditingName = false
    @State private var editedName = ""

    private var totalBooks:   Int { books.count }
    private var readBooks:    Int { books.filter { $0.status == .read }.count }
    private var readingBooks: Int { books.filter { $0.status == .reading }.count }
    private var wantBooks:    Int { totalBooks - readBooks - readingBooks }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    // Decode stored Base64 avatar image
    private var profileImage: UIImage? {
        guard !profileAvatarBase64.isEmpty,
              let data = Data(base64Encoded: profileAvatarBase64)
        else { return nil }
        return UIImage(data: data)
    }

    private var accentColor: Color {
        Color.named(profileIconColorName) ?? .indigo
    }

    var body: some View {
        NavigationStack {
            List {

                // ─── Profile ──────────────────────────────────────
                Section {
                    HStack(spacing: 16) {
                        // Avatar — tap opens a Menu anchored to the avatar
                        Menu {
                            PhotosPicker(selection: $photoItem, matching: .images) {
                                Label("Fotoğraflardan Seç", systemImage: "photo.on.rectangle.angled")
                            }
                            Button { showIconPicker = true } label: {
                                Label("İkon & Renk Seç", systemImage: "paintpalette")
                            }
                            if !profileAvatarBase64.isEmpty {
                                Button(role: .destructive) {
                                    profileAvatarBase64 = ""
                                } label: {
                                    Label("Fotoğrafı Kaldır", systemImage: "trash")
                                }
                            }
                        } label: {
                            avatarView
                        }

                        // Name — tap to edit
                        if isEditingName {
                            TextField("", text: $editedName, onCommit: {
                                if !editedName.trimmingCharacters(in: .whitespaces).isEmpty {
                                    profileName = editedName
                                }
                                isEditingName = false
                            })
                            .font(.title3.bold())
                            .autocorrectionDisabled()
                            .onAppear { editedName = profileName }
                        } else {
                            VStack(alignment: .leading, spacing: 4) {
                                Button {
                                    editedName = profileName
                                    isEditingName = true
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(profileName).font(.title3.bold()).foregroundStyle(.primary)
                                        Image(systemName: "pencil").font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                                Text("Kişisel Okuma Takipçisi").font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                // ─── Stats ────────────────────────────────────────
                Section("Statistics") {
                    NavigationLink(destination: StatDetailView(status: nil)) {
                        statRow("books.vertical.fill", .indigo, "Total Books", "\(totalBooks)")
                    }
                    NavigationLink(destination: StatDetailView(status: .read)) {
                        statRow("checkmark.circle.fill", .green, "Read", "\(readBooks)")
                    }
                    NavigationLink(destination: StatDetailView(status: .reading)) {
                        statRow("book.fill", .blue, "Reading", "\(readingBooks)")
                    }
                    NavigationLink(destination: StatDetailView(status: .wantToRead)) {
                        statRow("bookmark.fill", .orange, "Want to Read", "\(wantBooks)")
                    }
                }

                // ─── Appearance ───────────────────────────────────
                Section("Appearance") {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Theme", systemImage: "paintbrush.fill").font(.body)
                        HStack(spacing: 10) {
                            themeOption(id: "system", icon: "sparkles",    label: "System")
                            themeOption(id: "light",  icon: "sun.max",     label: "Light")
                            themeOption(id: "dark",   icon: "moon.stars",  label: "Dark")
                        }
                    }
                    .padding(.vertical, 6)
                }

                // ─── Data Management ──────────────────────────────
                Section("Data Management") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(LocalizedStringKey("Your Library Data")).font(.headline)
                        Text(LocalizedStringKey("All your books, lists, and reading progress are stored locally on your device. No data is sent to external servers."))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label(LocalizedStringKey("Delete All Books"), systemImage: "trash.fill")
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }

                // ─── About ────────────────────────────────────────
                Section("About") {
                    infoRow("info.circle", .blue, "Version",   appVersion)
                    infoRow("hammer",      .gray, "Build",     buildNumber)
                    infoRow("heart.fill",  .pink, "Developer", "Ömer Köse")
                }
            }
            .navigationTitle(LocalizedStringKey("Settings"))
            .alert(LocalizedStringKey("Delete All Books?"), isPresented: $showingDeleteAlert) {
                Button(LocalizedStringKey("Cancel"), role: .cancel) { }
                Button(LocalizedStringKey("Delete"), role: .destructive) { deleteAllBooks() }
            } message: {
                Text(LocalizedStringKey("Are you sure you want to delete your entire library? This action cannot be undone."))
            }
            .sheet(isPresented: $showIconPicker) {
                IconColorPickerSheet(iconName: $profileIconName, colorName: $profileIconColorName)
            }
            .onChange(of: photoItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let ui = UIImage(data: data),
                       let compressed = ui.jpegData(compressionQuality: 0.7) {
                        await MainActor.run {
                            profileAvatarBase64 = compressed.base64EncodedString()
                        }
                    }
                }
            }
        }
    }

    // MARK: - Avatar

    @ViewBuilder
    private var avatarView: some View {
        ZStack {
            if let img = profileImage {
                Image(uiImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 68, height: 68)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(LinearGradient(
                        colors: [accentColor, accentColor.opacity(0.6)],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 68, height: 68)
                Image(systemName: profileIconName)
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(.white)
            }
            // edit badge
            Circle()
                .fill(Color(.systemBackground))
                .frame(width: 20, height: 20)
                .overlay { Image(systemName: "pencil").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary) }
                .offset(x: 22, y: 22)
        }
    }

    // MARK: - Actions

    private func deleteAllBooks() {
        for book in books { modelContext.delete(book) }
        try? modelContext.save()
    }

    // MARK: - Theme Option

    @ViewBuilder
    private func themeOption(id: String, icon: String, label: LocalizedStringKey) -> some View {
        let isSelected = colorSchemeRaw == id
        Button { colorSchemeRaw = id } label: {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.title2).foregroundStyle(isSelected ? .white : .primary)
                Text(label).font(.caption.bold()).foregroundStyle(isSelected ? .white : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                isSelected
                    ? LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                    : LinearGradient(colors: [Color(.secondarySystemGroupedBackground),
                                              Color(.secondarySystemGroupedBackground)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(isSelected ? Color.clear : Color(.separator), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: colorSchemeRaw)
    }

    // MARK: - Row Helpers

    private func statRow(_ icon: String, _ color: Color, _ label: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color).frame(width: 28)
            Text(label)
            Spacer()
            Text(value).foregroundStyle(.secondary).fontWeight(.medium)
        }
    }

    private func infoRow(_ icon: String, _ color: Color, _ label: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color).frame(width: 28)
            Text(label)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Icon & Color Picker Sheet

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
        ("indigo", .indigo), ("purple", .purple), ("blue", .blue),
        ("teal", .teal), ("green", .green), ("orange", .orange),
        ("red", .red), ("pink", .pink), ("brown", .brown), ("gray", .gray)
    ]

    var body: some View {
        NavigationStack {
            Form {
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
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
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
            .navigationTitle("İkon & Renk")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tamam") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Color.named helper

extension Color {
    static func named(_ name: String) -> Color? {
        switch name {
        case "indigo":  return .indigo
        case "purple":  return .purple
        case "blue":    return .blue
        case "teal":    return .teal
        case "green":   return .green
        case "orange":  return .orange
        case "red":     return .red
        case "pink":    return .pink
        case "brown":   return .brown
        case "gray":    return .gray
        default:        return nil
        }
    }
}
