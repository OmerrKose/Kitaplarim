//
//  LoanBookSheet.swift
//  Kitaplarim
//
//  Sheet modal for lending a book to a person, managing due dates, reminders, and historical borrower suggestions.
//

import SwiftUI
import SwiftData

struct LoanBookSheet: View {
    @Bindable var book: Book
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var borrowerName: String = ""
    @State private var loanDate: Date = Date()
    @State private var hasDueDate: Bool = false
    @State private var dueDate: Date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    @State private var enableReminder: Bool = false
    @State private var showPermissionAlert: Bool = false
    @State private var previousBorrowers: [String] = []

    private var filteredSuggestions: [String] {
        let trimmed = borrowerName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return previousBorrowers
        }
        return previousBorrowers.filter {
            $0.localizedCaseInsensitiveContains(trimmed) && $0.caseInsensitiveCompare(trimmed) != .orderedSame
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                bookHeaderSection
                borrowerSection
                LoanBookDatesSection(
                    loanDate: $loanDate,
                    hasDueDate: $hasDueDate,
                    dueDate: $dueDate,
                    enableReminder: $enableReminder,
                    showPermissionAlert: $showPermissionAlert
                )
            }
            .navigationTitle("Ödünç Ver")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        saveLoan()
                    }
                    .font(.body.weight(.semibold))
                    .disabled(borrowerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .task {
                fetchPreviousBorrowers()
            }
            .tint(AppColors.accent)
            .logViewAppearance("LoanBookSheet")
        }
        .tint(AppColors.accent)
        .alert("Bildirimler kapalı", isPresented: $showPermissionAlert) {
            Button("Ayarlar'ı Aç") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text("Hatırlatma için Ayarlar > Kitaplarım > Bildirimler'den izin verebilirsin.")
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Subviews

    private var bookHeaderSection: some View {
        Section {
            HStack(spacing: AppSpacing.sm) {
                BookCoverView(
                    book: book,
                    width: 44,
                    height: 64,
                    cornerRadius: 6,
                    shadowRadius: 4
                )
                VStack(alignment: .leading, spacing: 3) {
                    Text(book.title)
                        .font(.headline)
                        .lineLimit(2)
                        .foregroundStyle(AppColors.primaryText)
                    if !book.authors.isEmpty {
                        Text(book.authors.joined(separator: ", "))
                            .font(.subheadline)
                            .lineLimit(1)
                            .foregroundStyle(AppColors.secondaryText)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var borrowerSection: some View {
        Section(header: Text("Kime Verildi?")) {
            TextField("Örn. Ali, Ayşe, Mehmet", text: $borrowerName)
                .font(.body)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .accessibilityLabel("Ödünç alan kişi")

            if !filteredSuggestions.isEmpty {
                BorrowerSuggestionsView(suggestions: filteredSuggestions) { name in
                    borrowerName = name
                }
            }
        }
    }

    // MARK: - Actions

    private func fetchPreviousBorrowers() {
        let descriptor = FetchDescriptor<Book>(
            predicate: #Predicate<Book> { $0.loanedTo != nil }
        )
        if let books = try? modelContext.fetch(descriptor) {
            let unique = Set(
                books.compactMap { $0.loanedTo?.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
            )
            previousBorrowers = unique.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
        }
    }

    private func saveLoan() {
        let trimmed = borrowerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let targetDueDate = hasDueDate ? dueDate : nil
        book.lend(to: trimmed, date: loanDate, dueDate: targetDueDate)

        if let targetDueDate, enableReminder {
            Task {
                await NotificationScheduler.shared.scheduleLoanReminder(
                    bookId: book.id,
                    title: book.title,
                    borrower: trimmed,
                    date: targetDueDate
                )
            }
        }

        HapticManager.notification(.success)
        dismiss()
    }
}
