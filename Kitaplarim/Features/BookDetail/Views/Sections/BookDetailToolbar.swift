//
//  BookDetailToolbar.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import SwiftUI

struct BookDetailToolbarModifier: ViewModifier {
    let book: Book
    let navTitleProgress: CGFloat
    let onEdit: () -> Void
    let onShare: () -> Void
    let onDelete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .principal) {
                    if navTitleProgress > 0 {
                        HStack(spacing: 8) {
                            BookCoverView(
                                book: book,
                                width: 16,
                                height: 24,
                                cornerRadius: AppRadius.cover,
                                shadowRadius: 1,
                                shadowY: 1
                            )

                            Text(book.title)
                                .font(.headline)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .minimumScaleFactor(0.85)
                                .foregroundStyle(AppColors.primaryText)
                        }
                        .frame(maxWidth: .infinity)
                        .opacity(navTitleProgress)
                        .scaleEffect(reduceMotion ? 1.0 : (0.85 + 0.15 * navTitleProgress))
                        .offset(y: reduceMotion ? 0 : ((1.0 - navTitleProgress) * 6))
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 4) {
                        Button {
                            onEdit()
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(AppColors.primaryText)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Düzenle")

                        Menu {
                            Button {
                                onShare()
                            } label: {
                                Label("Paylaş", systemImage: "square.and.arrow.up")
                            }

                            Button(role: .destructive) {
                                onDelete()
                            } label: {
                                Label("Kitaplıktan Sil", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(AppColors.primaryText)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Daha fazla işlem")
                    }
                }
            }
    }
}

extension View {
    func bookDetailToolbar(
        book: Book,
        navTitleProgress: CGFloat,
        onEdit: @escaping () -> Void,
        onShare: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) -> some View {
        modifier(
            BookDetailToolbarModifier(
                book: book,
                navTitleProgress: navTitleProgress,
                onEdit: onEdit,
                onShare: onShare,
                onDelete: onDelete
            )
        )
    }
}
