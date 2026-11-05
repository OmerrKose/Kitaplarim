//
//  BookDetailNotesSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailNotesSection: View {
    @Bindable var book: Book

    @State private var isEditingNotes = false
    @State private var notesText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Label("Kişisel Notlarım", systemImage: "note.text")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(AppColors.primaryText)

                Spacer()

                Button {
                    if isEditingNotes {
                        let trimmed = notesText.trimmingCharacters(in: .whitespacesAndNewlines)
                        book.personalNotes = trimmed.isEmpty ? nil : trimmed
                        book.updatedAt = Date()
                    }
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isEditingNotes.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isEditingNotes ? "checkmark" : "square.and.pencil")
                            .font(.system(size: 11, weight: .bold))
                        Text(isEditingNotes ? "Kaydet" : (book.personalNotes?.isEmpty == false ? "Düzenle" : "Not Ekle"))
                            .font(AppTypography.captionBold)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(isEditingNotes ? AppColors.primaryFill : AppColors.secondarySurface)
                    .foregroundStyle(isEditingNotes ? AppColors.onPrimaryFill : AppColors.primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            if isEditingNotes {
                TextEditor(text: $notesText)
                    .frame(minHeight: 110)
                    .padding(8)
                    .scrollContentBackground(.hidden)
                    .background(AppColors.secondarySurface)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.medium, color: AppColors.primary.opacity(0.4))
                    .toolbar {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("Bitti") {
                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                if isEditingNotes {
                                    let trimmed = notesText.trimmingCharacters(in: .whitespacesAndNewlines)
                                    book.personalNotes = trimmed.isEmpty ? nil : trimmed
                                    book.updatedAt = Date()
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        isEditingNotes = false
                                    }
                                }
                            }
                            .fontWeight(.semibold)
                        }
                    }
            } else if let notes = book.personalNotes, !notes.isEmpty {
                Text(notes)
                    .font(.body)
                    .foregroundStyle(AppColors.textPrimary.opacity(0.9))
                    .lineSpacing(5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isEditingNotes = true
                        }
                    }
            } else {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isEditingNotes = true
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "pencil.line")
                            .font(.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Text("Bu kitap hakkındaki düşüncelerinizi veya notlarınızı yazın...")
                            .font(.subheadline)
                            .foregroundStyle(AppColors.secondaryText)
                        Spacer()
                    }
                    .padding(12)
                    .background(AppColors.secondarySurface.opacity(0.7))
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .appCardStyle(cornerRadius: AppRadius.card)
        .appShadow(AppShadow.subtle)
        .onAppear {
            notesText = book.personalNotes ?? ""
        }
        .onChange(of: book.personalNotes) { _, newNotes in
            if !isEditingNotes {
                notesText = newNotes ?? ""
            }
        }
    }
}
