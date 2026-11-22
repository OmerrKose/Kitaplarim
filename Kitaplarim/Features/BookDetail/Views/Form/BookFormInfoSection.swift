//
//  BookFormInfoSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import SwiftUI

struct BookFormInfoSection: View {
    @Bindable var viewModel: BookFormViewModel

    var body: some View {
        Section {
            TokenInputField(
                title: "Yazar(lar)",
                placeholder: "Yazar ekle...",
                tokens: $viewModel.authors,
                suggestions: viewModel.allAuthors,
                icon: "person.fill"
            )
            FormTextFieldRow(
                icon: "doc.text",
                label: "Sayfa Sayısı",
                text: $viewModel.totalPages,
                placeholder: "0",
                keyboardType: .numberPad
            )
        } header: {
            Text("Temel Bilgiler")
                .font(.system(.headline, design: .serif).weight(.semibold))
                .foregroundStyle(AppColors.primaryText)
                .textCase(nil)
        }
    }
}
