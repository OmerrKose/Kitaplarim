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
            ScrollView {
                VStack(spacing: AppSpacing.lg) {

                    // MARK: - Action Buttons (Görüntü Kaynağı)
                    VStack(spacing: AppSpacing.sm) {
                        Text("Metin Tarama Yöntemi")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)

                        HStack(spacing: AppSpacing.md) {
                            // PhotosPicker Option Card
                            PhotosPicker(selection: $photoItem, matching: .images) {
                                VStack(spacing: 8) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.indigo.opacity(0.12))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: "photo.stack.fill")
                                            .font(.title3)
                                            .foregroundStyle(.indigo)
                                    }

                                    Text("Fotoğraf Seç")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)

                                    Text("Galeriden tarama")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(Color(.secondarySystemGroupedBackground))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color(.separator).opacity(0.4), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)

                            // Camera Option Card
                            Button {
                                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                    showCameraPicker = true
                                } else {
                                    errorMessage = "Kamera bu cihazda kullanılamıyor."
                                }
                            } label: {
                                VStack(spacing: 8) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.purple.opacity(0.12))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: "camera.viewfinder")
                                            .font(.title3)
                                            .foregroundStyle(.purple)
                                    }

                                    Text("Kamera ile Tara")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)

                                    Text("Anında fotoğrafla")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(Color(.secondarySystemGroupedBackground))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color(.separator).opacity(0.4), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // MARK: - Processing Indicator & Errors
                    if isProcessing {
                        HStack(spacing: 12) {
                            ProgressView()
                                .tint(.indigo)
                            Text("Görüntüdeki metin taranıyor...")
                                .font(.subheadline.bold())
                                .foregroundStyle(.indigo)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(AppSpacing.md)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.indigo.opacity(0.08))
                        )
                    }

                    if let error = errorMessage {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text(error)
                                .font(.caption.bold())
                                .foregroundStyle(.red)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(AppSpacing.md)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.red.opacity(0.08)))
                    }

                    // MARK: - Image Preview
                    if let image = selectedImage {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Seçilen Görüntü")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)

                            ZStack(alignment: .topTrailing) {
                                Image(uiImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(maxHeight: 180)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))

                                Button {
                                    withAnimation {
                                        selectedImage = nil
                                        photoItem = nil
                                    }
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(.white)
                                        .background(Circle().fill(Color.black.opacity(0.6)))
                                }
                                .padding(8)
                            }
                        }
                    }

                    // MARK: - Extracted Quote Text Box
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("Alıntı Metni", systemImage: "quote.opening")
                                .font(.headline)
                            Spacer()
                            if !quoteText.isEmpty {
                                Text("\(quoteText.count) karakter")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        ZStack(alignment: .topLeading) {
                            TextEditor(text: $quoteText)
                                .font(.system(.body, design: .serif))
                                .frame(minHeight: 130)
                                .padding(8)
                                .background(Color(.secondarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))

                            if quoteText.isEmpty && !isProcessing {
                                Text("Kitaptan bir alıntı yazın veya sayfayı tarayın...")
                                    .font(.system(.body, design: .serif))
                                    .foregroundStyle(.tertiary)
                                    .padding(.top, 16)
                                    .padding(.leading, 14)
                                    .allowsHitTesting(false)
                            }
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
                        )
                    }

                    // MARK: - Additional Details (Sayfa No & Not)
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        Text("Detaylar")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)

                        VStack(spacing: 12) {
                            HStack {
                                Image(systemName: "doc.text")
                                    .foregroundStyle(AppColors.primary)
                                    .frame(width: 24)
                                Text("Sayfa Numarası")
                                    .font(.subheadline)
                                Spacer()
                                TextField("Örn: 42", text: $pageInput)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 90)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(.tertiarySystemGroupedBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }

                            Divider()

                            HStack(alignment: .top) {
                                Image(systemName: "note.text")
                                    .foregroundStyle(.indigo)
                                    .frame(width: 24)
                                    .padding(.top, 4)
                                TextField("Kişisel Not (İsteğe bağlı)", text: $noteInput, axis: .vertical)
                                    .font(.subheadline)
                                    .lineLimit(1...3)
                            }
                        }
                        .padding(AppSpacing.md)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(.secondarySystemGroupedBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color(.separator).opacity(0.4), lineWidth: 1)
                        )
                    }

                }
                .padding(AppSpacing.md)
            }
            .background(Color(.systemGroupedBackground))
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
                .appColorScheme()
            }
            .onAppear {
                if let p = defaultPage, p > 0 {
                    pageInput = String(p)
                }
            }
            .logViewAppearance("OCRScannerView")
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
