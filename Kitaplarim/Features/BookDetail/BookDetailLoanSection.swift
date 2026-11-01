//
//  BookDetailLoanSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import SwiftUI

struct BookDetailLoanSection: View {
    @Bindable var book: Book
    let onLoan: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Ödünç")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(AppColors.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(alignment: .center, spacing: AppSpacing.sm) {
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                        .fill(book.isLoaned ? AppColors.warning.opacity(0.12) : AppColors.primary.opacity(0.10))
                        .frame(width: 32, height: 32)
                    Image(systemName: book.isLoaned ? "person.crop.circle.badge.clock" : "arrow.up.forward.square")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(book.isLoaned ? AppColors.warning : AppColors.primary)
                }

                if book.isLoaned {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(book.loanBorrowerDisplayText ?? "\(book.loanedTo ?? "")'de")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppColors.primaryText)
                                .lineLimit(1)

                            if book.isLoanOverdue {
                                Text("gecikti")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(AppColors.warning)
                                    .clipShape(Capsule())
                                    .fixedSize()
                            }
                        }

                        // Duration and due date share the second line so the first line never wraps.
                        let detailParts = [
                            book.daysLoanedText,
                            book.loanDueDate.map { "Son teslim: \($0.formatted(date: .abbreviated, time: .omitted))" }
                        ].compactMap { $0 }
                        if !detailParts.isEmpty {
                            Text(detailParts.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(book.isLoanOverdue ? AppColors.warning : AppColors.secondaryText)
                        }
                    }

                    Spacer()

                    Button {
                        HapticManager.notification(.success)
                        NotificationScheduler.cancelLoanReminder(bookId: book.id)
                        withAnimation(AppAnimation.springSnappy) {
                            book.returnFromLoan()
                        }
                    } label: {
                        Text("Geri Alındı")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppColors.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(AppColors.primaryLight)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Kitabı geri alındı olarak işaretle")
                } else {
                    Text("Kitaplığınızda")
                        .font(.subheadline)
                        .foregroundStyle(AppColors.secondaryText)

                    Spacer()

                    Button {
                        HapticManager.impact(.light)
                        onLoan()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "hand.raised.fill")
                                .font(.caption.weight(.semibold))
                            Text("Ödünç Ver")
                                .font(.subheadline.weight(.medium))
                        }
                        .foregroundStyle(AppColors.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppColors.primaryLight)
                        .clipShape(Capsule())
                    }
                    .accessibilityLabel("Kitabı ödünç ver")
                }
            }
            .padding(.horizontal, AppSpacing.cardPadding)
            .padding(.vertical, 10)
            .background(AppColors.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
            .appSubtleBorder(radius: AppRadius.medium)
            .appShadow(AppShadow.subtle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
