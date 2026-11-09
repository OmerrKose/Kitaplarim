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
                    OCRImageSourceSection(
                        photoItem: $photoItem,
                        selectedImage: $selectedImage,
                        isProcessing: isProcessing,
                        errorMessage: errorMessage,
                        onCameraTapped: handleCameraTap
                    )

                    OCRQuoteEditorSection(
                        quoteText: $quoteText,
                        pageInput: $pageInput,
                        noteInput: $noteInput,
                        isProcessing: isProcessing
                    )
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
                    Button("Kaydet") { saveQuote() }
                        .font(.body.bold())
                        .disabled(quoteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isProcessing)
                }
            }
            .onChange(of: photoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await processImage(image)
                    }
                }
            }
            .sheet(isPresented: $showCameraPicker) {
                CameraPickerView { image in
                    Task {
                        await processImage(image)
                    }
                }
                .ignoresSafeArea()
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

    private func handleCameraTap() {
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            showCameraPicker = true
        } else {
            errorMessage = "Kamera bu cihazda kullanılamıyor."
        }
    }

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
