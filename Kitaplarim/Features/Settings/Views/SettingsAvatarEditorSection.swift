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
    @AppStorage("profileIconColor") private var profileIconColorName: String = "library"

    @Binding var showIconPicker: Bool

    @State private var isEditingName = false
    @State private var editedName = ""
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?
    @FocusState private var nameFieldFocused: Bool

    private var accentColor: Color {
        Color.named(profileIconColorName) ?? AppColors.primaryFill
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
                            UserDefaults.standard.removeObject(forKey: "profilePhotoUpdatedAt")
                            SyncedSettings.recordChange(key: "profilePhotoUpdatedAt")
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
                                .font(AppTypography.cardTitle)
                                .autocorrectionDisabled()
                                .focused($nameFieldFocused)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous)
                                        .stroke(accentColor, lineWidth: 1.5)
                                        .background(
                                            RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous)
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
                                .font(AppTypography.cardTitle)
                            Button {
                                editedName = profileName
                                isEditingName = true
                                Task { @MainActor in
                                    try? await Task.sleep(for: .milliseconds(100))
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
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let encoded = await ProfileAvatar.encode(data) {
                    profileAvatarBase64 = encoded
                    let now = Date()
                    UserDefaults.standard.set(now.timeIntervalSince1970, forKey: "profilePhotoUpdatedAt")
                    SyncedSettings.recordChange(key: "profilePhotoUpdatedAt", at: now)
                    photoItem = nil
                }
            }
        }
    }

    /// Saves the trimmed name if non-empty and exits edit mode.
    private func commitName() {
        let trimmed = editedName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            profileName = trimmed
            SyncedSettings.recordChange(key: "profileName")
        }
        isEditingName = false
        nameFieldFocused = false
    }

    private var avatarView: some View {
        ZStack {
            if let img = ProfileAvatar.image(from: profileAvatarBase64) {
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
                .fill(AppColors.card)
                .frame(width: 20, height: 20)
                .overlay { Image(systemName: "pencil").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary) }
                .offset(x: 22, y: 22)
        }
    }
}
