//
//  OCRScannerView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import SwiftUI
import PhotosUI

struct OCRScannerView: View {
    let bookTitle: String
    let defaultPage: Int?
    let onSave: (BookQuote) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var photoItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var isProcessing = false
    @State private var errorMessage: String?

    @State private var quoteText: String = ""
    @State private var pageInput: String = ""
    @State private var noteInput: String = ""

    // Camera picker triggers
    @State private var showCameraPicker = false

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Image Source Buttons
                Section("Görüntü Kaynağı") {
                    VStack(spacing: 10) {
                        // PhotosPicker Full-Width Button
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            HStack {
                                Image(systemName: "photo.on.rectangle")
                                    .font(.subheadline)
                                Text("Fotoğraf Galerisinden Seç")
                                    .font(.subheadline.bold())
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white.opacity(0.7))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.indigo)

                        // Camera Picker Full-Width Button
                        Button {
                            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                showCameraPicker = true
                            } else {
                                errorMessage = "Kamera bu cihazda kullanılamıyor."
                            }
                        } label: {
                            HStack {
                                Image(systemName: "camera")
                                    .font(.subheadline)
                                Text("Kamera ile Canlı Tara")
                                    .font(.subheadline.bold())
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.indigo.opacity(0.7))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.indigo)
                    }
                    .padding(.vertical, 4)

                    if isProcessing {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("Görüntüdeki metin taranıyor...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    }

                    if let error = errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    if let image = selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxHeight: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .padding(.vertical, 4)
                    }
                }

                // MARK: - Extracted Quote Text
                Section("Alıntı Metni") {
                    TextEditor(text: $quoteText)
                        .frame(minHeight: 120)
                        .overlay(alignment: .topLeading) {
                            if quoteText.isEmpty && !isProcessing {
                                Text("Metin buraya gelecek veya elle girebilirsiniz...")
                                    .font(.body)
                                    .foregroundStyle(.tertiary)
                                    .padding(.top, 8)
                                    .padding(.leading, 5)
                            }
                        }
                }

                // MARK: - Additional Details
                Section("Alıntı Detayları") {
                    HStack {
                        Text("Sayfa No:")
                        Spacer()
                        TextField("Örn: 42", text: $pageInput)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                    }

                    TextField("Kişisel Not (İsteğe bağlı)", text: $noteInput)
                }
            }
            .navigationTitle("Alıntı Tara & Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        saveQuote()
                    }
                    .disabled(quoteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.bold)
                }
            }
            .onChange(of: photoItem) { _, newItem in
                Task {
                    guard let newItem = newItem else { return }
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        await processImage(uiImage)
                    }
                }
            }
            .sheet(isPresented: $showCameraPicker) {
                CameraPickerView { image in
                    Task {
                        await processImage(image)
                    }
                }
            }
            .onAppear {
                if let p = defaultPage, p > 0 {
                    pageInput = String(p)
                }
            }
        }
    }

    // MARK: - Helper Actions

    private func processImage(_ image: UIImage) async {
        await MainActor.run {
            selectedImage = image
            isProcessing = true
            errorMessage = nil
        }

        do {
            let extractedText = try await TextRecognitionService.shared.recognizeText(from: image)
            await MainActor.run {
                quoteText = extractedText
                isProcessing = false
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isProcessing = false
            }
        }
    }

    private func saveQuote() {
        let trimmedText = quoteText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }

        let pageNum = Int(pageInput)
        let trimmedNote = noteInput.trimmingCharacters(in: .whitespacesAndNewlines)

        let newQuote = BookQuote(
            text: trimmedText,
            pageNumber: pageNum,
            dateAdded: Date(),
            note: trimmedNote.isEmpty ? nil : trimmedNote
        )

        onSave(newQuote)
        dismiss()
    }
}

// MARK: - Camera Picker UIKit Wrapper

struct CameraPickerView: UIViewControllerRepresentable {
    let onImagePicked: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPickerView

        init(_ parent: CameraPickerView) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImagePicked(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
