//
//  BookFormPublicationSection.swift
//  Kitaplarim
//
//  Publication, publisher, categories, and ISBN form section.
//

import SwiftUI

struct BookFormPublicationSection: View {
    @Bindable var viewModel: BookFormViewModel

    var body: some View {
        Section {
            TokenInputField(
                title: "Yayınevi",
                placeholder: "Yayınevi ekle...",
                tokens: $viewModel.publishers,
                suggestions: viewModel.allPublishers,
                icon: "building.2"
            )

            TokenInputField(
                title: "Kategoriler",
                placeholder: "Kategori ekle...",
                tokens: $viewModel.categories,
                suggestions: viewModel.allCategories,
                icon: "folder"
            )

            BookFormOptionalDateRow(
                icon: "calendar",
                label: "Yayın Tarihi",
                date: $viewModel.publishedDate
            )

            FormTextFieldRow(
                icon: "barcode",
                label: "ISBN",
                text: $viewModel.isbn,
                placeholder: "ISBN-10 veya 13"
            )
        } header: {
            Text("Yayın ve Kategori")
                .font(.system(.headline, design: .serif).weight(.semibold))
                .foregroundStyle(AppColors.primaryText)
                .textCase(nil)
        }
    }
}
