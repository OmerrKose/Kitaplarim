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
                    .font(.headline)
                    .foregroundStyle(AppColors.primaryText)

                Spacer()

                Button {
                    if isEditingNotes {
                        book.personalNotes = notesText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notesText
                    }
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isEditingNotes.toggle()
                    }
                } label: {
                    Image(systemName: isEditingNotes ? "checkmark.circle.fill" : "pencil.circle")
                        .font(.title3)
                        .foregroundStyle(isEditingNotes ? AppColors.success : AppColors.textSecondary)
                }
            }

            if isEditingNotes {
                TextEditor(text: $notesText)
                    .frame(minHeight: 120)
                    .padding(AppSpacing.xs)
                    .background(AppColors.card)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.medium)
                    .toolbar {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("Bitti") {
                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                if isEditingNotes {
                                    book.personalNotes = notesText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notesText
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
                    .font(.subheadline)
                    .foregroundStyle(AppColors.secondaryText)
                    .lineSpacing(4)
            } else {
                Text("Not eklemek için düzenle ikonuna dokunun...")
                    .font(.subheadline)
                    .foregroundStyle(AppColors.tertiaryText)
                    .italic()
            }
        }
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
