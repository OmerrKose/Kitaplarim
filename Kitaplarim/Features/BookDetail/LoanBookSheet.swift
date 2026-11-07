//
//  LoanBookSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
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

    private var reminderToggleBinding: Binding<Bool> {
        Binding(
            get: { enableReminder },
            set: { enabled in
                if enabled {
                    Task { @MainActor in
                        let result = await NotificationScheduler.shared.checkAndRequestPermission()
                        switch result {
                        case .granted:
                            enableReminder = true
                        case .denied:
                            enableReminder = false
                            showPermissionAlert = true
                        }
                    }
                } else {
                    enableReminder = false
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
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

                Section(header: Text("Kime Verildi?")) {
                    TextField("Örn. Ali, Ayşe, Mehmet", text: $borrowerName)
                        .font(.body)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .accessibilityLabel("Ödünç alan kişi")

                    if !filteredSuggestions.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Önceki Ödünç Alanlar")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppColors.secondaryText)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(filteredSuggestions, id: \.self) { name in
                                        Button {
                                            HapticManager.selection()
                                            borrowerName = name
                                        } label: {
                                            HStack(spacing: 4) {
                                                Image(systemName: "person.fill")
                                                    .font(.system(size: 10))
                                                Text(name)
                                                    .font(.caption.weight(.medium))
                                            }
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(AppColors.secondarySurface)
                                            .foregroundStyle(AppColors.primaryText)
                                            .clipShape(Capsule())
                                            .appCapsuleBorder(color: AppColors.border)
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Önerilen kişi: \(name)")
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section(header: Text("Tarih Bilgileri")) {
                    DatePicker(
                        "Ödünç Tarihi",
                        selection: $loanDate,
                        in: ...Date(),
                        displayedComponents: [.date]
                    )

                    Toggle("Teslim Tarihi Belirle", isOn: $hasDueDate.animation(.spring(response: 0.3)))

                    if hasDueDate {
                        DatePicker(
                            "Teslim Tarihi",
                            selection: $dueDate,
                            in: loanDate...,
                            displayedComponents: [.date]
                        )

                        Toggle("Teslim Günü Hatırlatıcı Kur", isOn: reminderToggleBinding)
                            .accessibilityHint("Teslim gününde yerel bildirim gönderir")
                    }
                }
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
