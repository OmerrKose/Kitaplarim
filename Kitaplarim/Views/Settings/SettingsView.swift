//
//  SettingsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 19.02.2026.
//

import SwiftUI
import SwiftData
import PhotosUI
import Charts

struct SettingsView: View {
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("profileAvatarBase64") private var profileAvatarBase64: String = ""
    @AppStorage("profileIconName") private var profileIconName: String = "books.vertical.fill"
    @AppStorage("profileIconColor") private var profileIconColorName: String = "indigo"
    @Environment(\.modelContext) private var modelContext
    @Query private var books: [Book]

    @State private var showingDeleteAlert = false
    @State private var toast: ToastMessage? = nil
    @State private var statsVM = StatisticsViewModel()
    @State private var showIconPicker = false
    @State private var isEditingName = false
    @State private var editedName = ""

    // Fix 6: PhotosPicker'ı Menu'den bağımsız tut — isPresented ile iOS 17+ API kullanılıyor
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?

    @FocusState private var nameFieldFocused: Bool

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
                            // Fix 6: PhotosPicker'ı Menu label'ı içinde değil, button trigger olarak kullan
                            Button {
                                showPhotoPicker = true
                            } label: {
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

                        // Fix 7 & 9: İsim düzenleme — görsel edit modu + Done butonu
                        if isEditingName {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    TextField("İsim", text: $editedName)
                                        .font(.title3.bold())
                                        .autocorrectionDisabled()
                                        .focused($nameFieldFocused)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(accentColor, lineWidth: 1.5)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 8)
                                                        .fill(accentColor.opacity(0.06))
                                                )
                                        )
                                        // Fix 9: klavye Done ile kaydeder
                                        .onSubmit { commitName() }
                                        .toolbar {
                                            ToolbarItemGroup(placement: .keyboard) {
                                                Spacer()
                                                Button("Bitti") { commitName() }
                                                    .fontWeight(.semibold)
                                            }
                                        }

                                    // Kaydet butonu
                                    Button {
                                        commitName()
                                    } label: {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(accentColor)
                                    }
                                    .buttonStyle(.plain)

                                    // İptal butonu
                                    Button {
                                        isEditingName = false
                                        nameFieldFocused = false
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .onAppear {
                                editedName = profileName
                                nameFieldFocused = true
                            }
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
                Section("İstatistikler & Hedefler") {
                    NavigationLink(destination: ReadingGoalsDashboardView()) {
                        HStack {
                            Image(systemName: "target")
                                .foregroundStyle(.purple)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Okuma Hedefleri & Analiz")
                                    .fontWeight(.medium)
                                Text("Yıllık Hedef, Grafikler & Rozetler")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(.tertiary)
                        }
                    }

                    NavigationLink(destination: StatDetailView(status: nil)) {
                        statRow("books.vertical.fill", .indigo, "Toplam Kitap", "\(totalBooks)")
                    }
                    NavigationLink(destination: StatDetailView(status: .read)) {
                        statRow("checkmark.circle.fill", .green, "Okunan", "\(readBooks)")
                    }
                    NavigationLink(destination: StatDetailView(status: .reading)) {
                        statRow("book.fill", .blue, "Okunuyor", "\(readingBooks)")
                    }
                    NavigationLink(destination: StatDetailView(status: .wantToRead)) {
                        statRow("bookmark.fill", .orange, "Okunacak", "\(wantBooks)")
                    }
                    
                    if totalBooks > 0 {
                        HStack {
                            Spacer()
                            Chart {
                                SectorMark(
                                    angle: .value("Okunan", readBooks),
                                    innerRadius: .ratio(0.65),
                                    angularInset: 2
                                )
                                .foregroundStyle(.green)
                                .cornerRadius(4)
                                
                                SectorMark(
                                    angle: .value("Okunuyor", readingBooks),
                                    innerRadius: .ratio(0.65),
                                    angularInset: 2
                                )
                                .foregroundStyle(.blue)
                                .cornerRadius(4)
                                
                                SectorMark(
                                    angle: .value("Okunacak", wantBooks),
                                    innerRadius: .ratio(0.65),
                                    angularInset: 2
                                )
                                .foregroundStyle(.orange)
                                .cornerRadius(4)
                            }
                            .frame(width: 130, height: 130)
                            .overlay {
                                VStack(spacing: 2) {
                                    Text("\(totalBooks)")
                                        .font(.title2.bold())
                                    Text("kitap")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                        }
                        .padding(.vertical, 8)
                    }
                }

                // ─── Appearance ───────────────────────────────────
                Section("Görünüm") {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Tema", systemImage: "paintbrush.fill").font(.body)
                        HStack(spacing: 10) {
                            themeOption(id: "system", icon: "sparkles",    label: "Sistem")
                            themeOption(id: "light",  icon: "sun.max",     label: "Açık")
                            themeOption(id: "dark",   icon: "moon.stars",  label: "Koyu")
                        }
                    }
                    .padding(.vertical, 6)
                }

                // ─── Data Management ──────────────────────────────
                Section {
                    NavigationLink(destination: ImportExportView()) {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundStyle(.indigo)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Yedekleme & İçe Aktarma")
                                    .fontWeight(.medium)
                                Text("Goodreads CSV & Kütüphane Yedeği")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(.tertiary)
                        }
                    }

                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash.fill")
                                .foregroundStyle(.red)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Tüm Kitapları Sil")
                                    .fontWeight(.medium)
                                    .foregroundStyle(.red)
                                Text("Kütüphanedeki tüm kitap ve alıntı verilerini sıfırlar")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(.tertiary)
                        }
                    }
                } header: {
                    Text("Veri Yönetimi")
                } footer: {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundStyle(.indigo)
                            .font(.caption)
                        Text("Tüm kitaplarınız, listeleriniz ve okuma ilerlemeniz cihazınızda yerel ve CloudKit ile iCloud hesabınızda güvenle saklanır.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 6)
                    .padding(.bottom, 60)
                }

                // ─── About ────────────────────────────────────────
                Section("Hakkında") {
                    infoRow("info.circle", .blue, "Sürüm",     appVersion)
                    infoRow("hammer",      .gray, "Build",      buildNumber)
                    infoRow("heart.fill",  .pink, "Geliştirici", "Ömer Köse")
                }
            }
            .navigationTitle("Ayarlar")
            .alert("Tüm Kitaplar Silinsin mi?", isPresented: $showingDeleteAlert) {
                Button("İptal", role: .cancel) { }
                Button("Sil", role: .destructive) { 
                    deleteAllBooks() 
                    toast = ToastMessage(message: "Tüm kitaplar silindi", type: .warning)
                }
            } message: {
                Text("Tüm kütüphanenizi silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.")
            }
            .sheet(isPresented: $showIconPicker) {
                IconColorPickerSheet(iconName: $profileIconName, colorName: $profileIconColorName)
            }
            // Fix 6: PhotosPicker doğrudan view'e bağlı, Menu içinde değil
            .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
            .onChange(of: photoItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let ui = UIImage(data: data),
                       // TODO: Migrate to file-based storage for better performance
                       let compressed = ui.jpegData(compressionQuality: 0.5) {
                        await MainActor.run {
                            profileAvatarBase64 = compressed.base64EncodedString()
                            photoItem = nil  // Reset for next selection
                        }
                    }
                }
            }
            .toast($toast)
            .onAppear {
                statsVM.update(from: books)
            }
            .onChange(of: books.count) { _, _ in
                statsVM.update(from: books)
            }
        }
    }

    // MARK: - Commit name edit

    private func commitName() {
        let trimmed = editedName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            profileName = trimmed
        }
        isEditingName = false
        nameFieldFocused = false
    }

    // MARK: - Avatar

    var avatarView: some View {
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
    private func themeOption(id: String, icon: String, label: String) -> some View {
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

    private func statRow(_ icon: String, _ color: Color, _ label: String, _ value: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color).frame(width: 28)
            Text(label)
            Spacer()
            Text(value).foregroundStyle(.secondary).fontWeight(.medium)
        }
    }

    private func infoRow(_ icon: String, _ color: Color, _ label: String, _ value: String) -> some View {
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
