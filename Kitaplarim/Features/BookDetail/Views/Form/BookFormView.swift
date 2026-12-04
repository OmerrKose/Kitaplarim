//
//  BookFormView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 19.04.2026.
//
//  Unified form for adding a new book (BookFormView()) or
//  editing an existing one (BookFormView(book: someBook)).

import SwiftUI
import SwiftData

struct BookFormView: View {

    @State private var viewModel: BookFormViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    /// Add mode – empty form, inserts a new Book on save.
    init() {
        _viewModel = State(initialValue: BookFormViewModel())
    }

    /// Edit mode – pre-fills form from the given book, updates it on save.
    init(book: Book) {
        _viewModel = State(initialValue: BookFormViewModel(book: book))
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                BookFormCoverHeaderSection(viewModel: viewModel)
                BookFormStatusSection(viewModel: viewModel)
                BookFormInfoSection(viewModel: viewModel)
                BookFormPublicationSection(viewModel: viewModel)
                BookFormAdditionalInfoSection(viewModel: viewModel)
                }
                // Warm card rows instead of the cool system gray.
                .listRowBackground(AppColors.card)
            }
            .scrollDismissesKeyboard(.interactively)
            .dismissKeyboardOnTap()
            .paperListBackground()
            .navigationTitle(viewModel.navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        viewModel.save(in: modelContext)
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.primaryFill)
                    .disabled(!viewModel.canSave)
                }
            }
            .onAppear {
                viewModel.populateIfEditing()
            }
            .onChange(of: viewModel.selectedPhoto) { _, newValue in
                Task {
                    await viewModel.handlePhotoSelection(newValue)
                }
            }
            .logViewAppearance("BookFormView")
            .task {
                await viewModel.loadSuggestions(in: modelContext)
            }
        }
    }
}
