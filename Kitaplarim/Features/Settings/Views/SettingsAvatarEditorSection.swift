//
//  SettingsAvatarEditorSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI
import PhotosUI

struct SettingsAvatarEditorSection: View {
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("profileAvatarBase64") private var profileAvatarBase64: String = ""
    @AppStorage("profileIconName") private var profileIconName: String = "books.vertical.fill"
    @AppStorage("profileIconColor") private var profileIconColorName: String = "indigo"

    @Binding var showIconPicker: Bool

    @State private var isEditingName = false
    @State private var editedName = ""
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?
    /// Decoded avatar cached from `profileAvatarBase64` so it isn't decoded on every render.
    @State private var profileImage: UIImage? = nil
    @FocusState private var nameFieldFocused: Bool

    private var accentColor: Color {
        Color.named(profileIconColorName) ?? .indigo
    }

    var body: some View {
        Section {
            HStack(spacing: 16) {
                // Avatar — tap opens a Menu anchored to the avatar
                Menu {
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

                if isEditingName {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            TextField("İsim", text: $editedName)
                                .font(.system(.title3, design: .serif).bold())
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
                                .onSubmit { commitName() }
                                .toolbar {
                                    ToolbarItemGroup(placement: .keyboard) {
                                        Spacer()
                                        Button("Bitti") { commitName() }
                                            .fontWeight(.semibold)
                                            .tint(accentColor)
                                    }
                                }

                            Button {
                                commitName()
                            } label: {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(accentColor)
                            }
                            .buttonStyle(.plain)

                            Button {
                                isEditingName = false
                                nameFieldFocused = false
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        Text("Bitti'ye veya ✓'e dokunarak kaydedin")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(profileName)
                                .font(.system(.title3, design: .serif).bold())
                            Button {
                                editedName = profileName
                                isEditingName = true
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                    nameFieldFocused = true
                                }
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        Text("Kişisel Kütüphane")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            .padding(.vertical, 8)
        }
        .listRowBackground(Color.clear)
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let ui = UIImage(data: data),
                   let compressed = ui.jpegData(compressionQuality: 0.5) {
                    await MainActor.run {
                        profileAvatarBase64 = compressed.base64EncodedString()
                        photoItem = nil
                    }
                }
            }
        }
        .onAppear {
            updateProfileImage(from: profileAvatarBase64)
        }
        .onChange(of: profileAvatarBase64) { _, newBase64 in
            updateProfileImage(from: newBase64)
        }
    }

    /// Saves the trimmed name if non-empty and exits edit mode.
    private func commitName() {
        let trimmed = editedName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            profileName = trimmed
        }
        isEditingName = false
        nameFieldFocused = false
    }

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
            Circle()
                .fill(Color(.systemBackground))
                .frame(width: 20, height: 20)
                .overlay { Image(systemName: "pencil").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary) }
                .offset(x: 22, y: 22)
        }
    }

    /// Decodes the stored base64 avatar into `profileImage`, or clears it.
    private func updateProfileImage(from base64: String) {
        guard !base64.isEmpty,
              let data = Data(base64Encoded: base64) else {
            profileImage = nil
            return
        }
        profileImage = UIImage(data: data)
    }
}
