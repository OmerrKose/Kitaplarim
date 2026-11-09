//
//  BookFormAdditionalInfoSection.swift
//  Kitaplarim
//
//  Progressive disclosure section for series, translators, languages, publication place, and purchase details.
//

import SwiftUI

struct BookFormAdditionalInfoSection: View {
    @Bindable var viewModel: BookFormViewModel

    var body: some View {
        Section {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    viewModel.isAdditionalInfoExpanded.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "slider.horizontal.2.square")
                        .foregroundStyle(AppColors.accent)
                        .frame(width: 20)
                    Text("Ek Bilgiler")
                        .font(.system(.headline, design: .serif).weight(.semibold))
                        .foregroundStyle(AppColors.primaryText)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppColors.secondaryText)
                        .rotationEffect(.degrees(viewModel.isAdditionalInfoExpanded ? 90 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Ek Bilgiler")
            .accessibilityValue(viewModel.isAdditionalInfoExpanded ? "Genişletildi" : "Daraltıldı")
            .accessibilityAddTraits(.isButton)

            if viewModel.isAdditionalInfoExpanded {
                FormTextFieldRow(
                    icon: "books.vertical",
                    label: "Seri",
                    text: $viewModel.series,
                    placeholder: "Seri adı"
                )
                FormTextFieldRow(
                    icon: "number",
                    label: "Cilt / Sıra",
                    text: $viewModel.seriesNumber,
                    placeholder: "Cilt / numara (örn. 2 veya 2.5)"
                )
                TokenInputField(
                    title: "Çevirmenler",
                    placeholder: "Çevirmen ekle...",
                    tokens: $viewModel.translators,
                    suggestions: viewModel.allTranslators,
                    icon: "person.2"
                )
                TokenInputField(
                    title: "Diller",
                    placeholder: "Dil ekle...",
                    tokens: $viewModel.languages,
                    suggestions: viewModel.allLanguages,
                    icon: "globe"
                )
                TokenInputField(
                    title: "Etiketler",
                    placeholder: "Etiket ekle...",
                    tokens: $viewModel.tags,
                    suggestions: viewModel.allTags,
                    icon: "tag"
                )
                FormTextFieldRow(
                    icon: "mappin.and.ellipse",
                    label: "Yayın Yeri",
                    text: $viewModel.publicationPlace,
                    placeholder: "Şehir, Ülke"
                )
                BookFormOptionalDateRow(
                    icon: "clock.arrow.circlepath",
                    label: "İlk Yayın Tarihi",
                    date: $viewModel.originalPublishedDate
                )
                BookFormOptionalDateRow(
                    icon: "cart.badge.plus",
                    label: "Satın Alma Tarihi",
                    date: $viewModel.purchaseDate
                )
                FormTextFieldRow(
                    icon: "banknote",
                    label: "Fiyat",
                    text: $viewModel.purchasePrice,
                    placeholder: "0,00",
                    keyboardType: .decimalPad
                )
                FormTextFieldRow(
                    icon: "dollarsign.circle",
                    label: "Para Birimi",
                    text: $viewModel.purchaseCurrency,
                    placeholder: "USD, TRY..."
                )
            }
        }
    }
}
