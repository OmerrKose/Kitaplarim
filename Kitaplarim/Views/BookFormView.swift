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
import PhotosUI

// MARK: - Keyboard Dismiss Helper

private extension View {
    /// Herhangi bir yere tıklanınca klavyeyi kapatır.
    func dismissKeyboardOnTap() -> some View {
        self.onTapGesture {
            UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder),
                to: nil, from: nil, for: nil
            )
        }
    }
}

struct BookFormView: View {

    // MARK: - Mode

    private enum Mode {
        case add
        case edit(Book)
    }

    private let mode: Mode

    /// Add mode – empty form, inserts a new Book on save.
    init() { mode = .add }

    /// Edit mode – pre-fills form from the given book, updates it on save.
    init(book: Book) { mode = .edit(book) }

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - Suggestions source

    @Query private var allBooks: [Book]

    // MARK: - Photo picker

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var coverImageData: Data?

    // MARK: - Form state

    @State private var status: ReadingStatus = .wantToRead
    @State private var title = ""
    @State private var authors:     [String] = []
    @State private var translators: [String] = []
    @State private var categories:  [String] = []
    @State private var tags:        [String] = []
    @State private var series = ""
    @State private var seriesNumber = ""
    @State private var languages:   [String] = []

    @State private var publishers:       [String] = []
    @State private var publicationPlace = ""
    @State private var totalPages = ""
    @State private var isbn = ""

    // Optional dates — nil = boş bırakıldı, toggle yok
    @State private var publishedDate: Date? = nil
    @State private var originalPublishedDate: Date? = nil

    // Satın alma — toggle hala anlamlı (bilgi var/yok)
    @State private var hasPurchaseInfo = false
    @State private var purchaseDate: Date = Date()
    @State private var purchasePrice = ""
    @State private var purchaseCurrency = ""

    // MARK: - Date formatter (yyyy-MM-dd ↔ Date)

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    // MARK: - Suggestion lists

    private var allAuthors:     [String] { Array(Set(allBooks.flatMap { $0.authors })).sorted() }
    private var allTranslators: [String] { Array(Set(allBooks.compactMap { $0.translators }.flatMap { $0 })).sorted() }
    private var allCategories:  [String] { Array(Set(allBooks.compactMap { $0.categories }.flatMap { $0 } + allBooks.compactMap { $0.genre })).sorted() }
    private var allTags:        [String] { Array(Set(allBooks.compactMap { $0.tags }.flatMap { $0 })).sorted() }
    private var allPublishers:  [String] { Array(Set(allBooks.compactMap { $0.publisher })).sorted() }
    private var allLanguages:   [String] { Array(Set(allBooks.compactMap { $0.languages }.flatMap { $0 })).sorted() }

    // MARK: - Nav title

    private var navTitle: LocalizedStringKey {
        switch mode {
        case .add:  return "Kitap Ekle"
        case .edit: return "Kitabı Düzenle"
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                coverSection
                statusSection
                infoSection
                classificationSection
                detailsSection
                publicationSection
                purchaseSection
            }
            // Klavye kapatma: scroll ile de kapanır, arka plana tap ile de
            .scrollDismissesKeyboard(.interactively)
            // Form'un arka planına tap → klavye kapat
            .background(
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                    }
            )
            .navigationTitle(navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save(); dismiss() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: populateIfEditing)
            .onChange(of: selectedPhoto) { _, newValue in
                Task {
                    if let data = try? await newValue?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data),
                       let compressed = uiImage.jpegData(compressionQuality: 0.7) {
                        await MainActor.run { coverImageData = compressed }
                    }
                }
            }
        }
    }

    // ──────────────────────────────────────────────────────────
    // MARK: - Sections
    // ──────────────────────────────────────────────────────────

    private var coverSection: some View {
        Section {
            VStack(spacing: 12) {
                Group {
                    if let data = coverImageData, let ui = UIImage(data: data) {
                        Image(uiImage: ui)
                            .resizable().aspectRatio(contentMode: .fit)
                            .frame(height: 200).cornerRadius(12).shadow(radius: 4)
                    } else if case .edit(let book) = mode, let url = book.thumbnailURL {
                        AsyncImage(url: url) { img in
                            img.resizable().aspectRatio(contentMode: .fit)
                                .frame(height: 200).cornerRadius(12)
                        } placeholder: { coverPlaceholder }
                    } else {
                        coverPlaceholder
                    }
                }

                HStack(spacing: 14) {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label(
                            coverImageData == nil ? "Kapak Ekle" : "Kapağı Değiştir",
                            systemImage: "photo.on.rectangle.angled"
                        )
                    }
                    .buttonStyle(.bordered)

                    if coverImageData != nil {
                        Button(role: .destructive) {
                            coverImageData = nil
                            selectedPhoto = nil
                        } label: {
                            Label("Kaldır", systemImage: "trash")
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }

    private var coverPlaceholder: some View {
        RoundedRectangle(cornerRadius: 12)
            .foregroundStyle(Color(uiColor: .secondarySystemBackground))
            .frame(height: 160)
            .overlay {
                VStack(spacing: 8) {
                    Image(systemName: "book.closed").font(.system(size: 44)).foregroundStyle(.secondary)
                    Text("Kapak Yok").font(.caption).foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 40)
    }

    private var statusSection: some View {
        Section {
            Picker("Okuma Durumu", selection: $status) {
                ForEach(ReadingStatus.allCases) { s in
                    Text(LocalizedStringKey(s.rawValue)).tag(s)
                }
            }
            .pickerStyle(.segmented)
            .listRowSeparator(.hidden)
        } header: {
            Text("Okuma Durumu")
        }
    }

    private var infoSection: some View {
        Section {
            labeledField(icon: "text.cursor", label: "Başlık", text: $title, placeholder: "Kitap başlığı")
            TokenInputField(title: "Yazar(lar)", placeholder: "Yazar ekle...",
                            tokens: $authors, suggestions: allAuthors, icon: "person.fill")
        } header: {
            Text("Kitap Bilgileri")
        }
    }

    private var classificationSection: some View {
        Section {
            TokenInputField(title: "Kategoriler", placeholder: "Kategori ekle...",
                            tokens: $categories, suggestions: allCategories, icon: "folder")
            TokenInputField(title: "Etiketler", placeholder: "Etiket ekle...",
                            tokens: $tags, suggestions: allTags, icon: "tag")
        } header: {
            Text("Sınıflandırma")
        }
    }

    private var detailsSection: some View {
        Section {
            TokenInputField(title: "Çevirmenler", placeholder: "Çevirmen ekle...",
                            tokens: $translators, suggestions: allTranslators, icon: "person.2")
            TokenInputField(title: "Diller", placeholder: "Dil ekle...",
                            tokens: $languages, suggestions: allLanguages, icon: "globe")
            labeledField(icon: "books.vertical", label: "Seri", text: $series, placeholder: "Seri adı")
            if !series.isEmpty {
                labeledField(icon: "number", label: "Numara", text: $seriesNumber, placeholder: "Cilt / numara")
            }
        } header: {
            Text("Detaylar")
        }
    }

    private var publicationSection: some View {
        Section {
            TokenInputField(title: "Yayınevi", placeholder: "Yayınevi ekle...",
                            tokens: $publishers, suggestions: allPublishers, icon: "building.2")

            labeledField(icon: "mappin.and.ellipse", label: "Yayın Yeri",
                         text: $publicationPlace, placeholder: "Şehir, Ülke")

            // Yayın Tarihi — toggle yok, her zaman görünür, opsiyonel temizlenebilir
            optionalDateRow(
                icon: "calendar",
                label: "Yayın Tarihi",
                date: $publishedDate
            )

            // Orijinal Yayın Tarihi
            optionalDateRow(
                icon: "clock.arrow.circlepath",
                label: "Orijinal Yayın Tarihi",
                date: $originalPublishedDate
            )

            labeledField(icon: "doc.text", label: "Sayfa Sayısı", text: $totalPages,
                         placeholder: "0", keyboardType: .numberPad)

            labeledField(icon: "barcode", label: "ISBN", text: $isbn, placeholder: "ISBN-10 veya 13")

        } header: {
            Text("Yayın Bilgileri")
        }
    }

    private var purchaseSection: some View {
        Section {
            Toggle("Satın Alma Bilgisi Ekle", isOn: $hasPurchaseInfo.animation())
                .tint(.indigo)

            if hasPurchaseInfo {
                optionalDateRow(
                    icon: "cart.badge.plus",
                    label: "Satın Alma Tarihi",
                    date: Binding(
                        get: { purchaseDate },
                        set: { purchaseDate = $0 ?? Date() }
                    )
                )

                labeledField(icon: "dollarsign.circle", label: "Para Birimi",
                             text: $purchaseCurrency, placeholder: "USD, TRY...")

                labeledField(icon: "banknote", label: "Fiyat",
                             text: $purchasePrice, placeholder: "0,00", keyboardType: .decimalPad)
            }
        } header: {
            Text("Satın Alma Geçmişi")
        }
    }

    // ──────────────────────────────────────────────────────────
    // MARK: - Helpers
    // ──────────────────────────────────────────────────────────

    /// Her zaman görünür tarih satırı: sol ikon+etiket, sağda compact DatePicker.
    /// Sağ tarafta küçük "✕" butonu ile temizlenir (nil → boş bırakıldı anlamı).
    @ViewBuilder
    private func optionalDateRow(icon: String, label: String, date: Binding<Date?>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.indigo)
                .frame(width: 22)

            if let unwrapped = date.wrappedValue {
                // Tarih seçilmiş: DatePicker + temizle butonu
                DatePicker(
                    label,
                    selection: Binding(
                        get: { unwrapped },
                        set: { date.wrappedValue = $0 }
                    ),
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                .environment(\.locale, Locale(identifier: "tr_TR"))

                Button {
                    withAnimation { date.wrappedValue = nil }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)

            } else {
                // Tarih seçilmemiş: pasif görünüm + dokununca bugünü set et
                Text(label)
                    .foregroundStyle(.primary)
                Spacer()
                Button {
                    withAnimation { date.wrappedValue = Date() }
                } label: {
                    Text("Seç")
                        .font(.subheadline)
                        .foregroundStyle(.indigo)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// Consistent labeled row: icon + label on the left, trailing text field on the right.
    private func labeledField(
        icon: String,
        label: String,
        text: Binding<String>,
        placeholder: String,
        keyboardType: UIKeyboardType = .default
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(.indigo).frame(width: 22)
            Text(LocalizedStringKey(label)).foregroundStyle(.primary)
            Spacer(minLength: 8)
            TextField(LocalizedStringKey(placeholder), text: text)
                .keyboardType(keyboardType)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(.secondary)
                .textInputAutocapitalization(.never)
        }
    }

    // ──────────────────────────────────────────────────────────
    // MARK: - Populate (edit mode only)
    // ──────────────────────────────────────────────────────────

    private func populateIfEditing() {
        guard case .edit(let book) = mode else { return }

        coverImageData = book.coverImageData
        status         = book.status
        title          = book.title
        authors        = book.authors

        var cats = book.categories ?? []
        if let g = book.genre, !cats.contains(g) { cats.append(g) }
        categories  = cats
        tags        = book.tags ?? []
        translators = book.translators ?? []
        series      = book.series ?? ""
        seriesNumber = book.seriesNumber ?? ""
        languages   = book.languages ?? []

        if let pub = book.publisher, !pub.isEmpty { publishers = [pub] }
        publicationPlace = book.publicationPlace ?? ""
        totalPages       = book.pageCount.map { String($0) } ?? ""
        isbn             = book.isbn ?? ""

        // Parse existing String dates (yyyy-MM-dd or plain year) → Date?
        if let str = book.publishedDate, !str.isEmpty {
            publishedDate = dateFormatter.date(from: str)
                ?? Calendar.current.date(from: DateComponents(year: Int(str)))
        }
        if let str = book.originalPublishedDate, !str.isEmpty {
            originalPublishedDate = dateFormatter.date(from: str)
                ?? Calendar.current.date(from: DateComponents(year: Int(str)))
        }

        if let pDate = book.purchaseDate {
            hasPurchaseInfo  = true
            purchaseDate     = pDate
            purchasePrice    = book.purchasePrice.map { String(format: "%.2f", $0) } ?? ""
            purchaseCurrency = book.purchaseCurrency ?? ""
        }
    }

    // ──────────────────────────────────────────────────────────
    // MARK: - Save
    // ──────────────────────────────────────────────────────────

    private func save() {
        let cleanTitle    = title.trimmingCharacters(in: .whitespaces)
        let publisherVal  = publishers.first.flatMap { $0.isEmpty ? nil : $0 }
        let pubDateStr    = publishedDate.map { dateFormatter.string(from: $0) }
        let origDateStr   = originalPublishedDate.map { dateFormatter.string(from: $0) }
        let priceVal      = hasPurchaseInfo ? Double(purchasePrice.replacingOccurrences(of: ",", with: ".")) : nil

        switch mode {

        case .add:
            let newBook = Book(
                title:                 cleanTitle,
                authors:               authors.isEmpty ? [] : authors,
                pageCount:             Int(totalPages),
                publisher:             publisherVal,
                publishedDate:         pubDateStr,
                genre:                 categories.first,
                categories:            categories.isEmpty    ? nil : categories,
                tags:                  tags.isEmpty         ? nil : tags,
                translators:           translators.isEmpty  ? nil : translators,
                series:                series.isEmpty       ? nil : series,
                seriesNumber:          seriesNumber.isEmpty ? nil : seriesNumber,
                languages:             languages.isEmpty    ? nil : languages,
                publicationPlace:      publicationPlace.isEmpty ? nil : publicationPlace,
                originalPublishedDate: origDateStr,
                purchaseDate:          hasPurchaseInfo ? purchaseDate : nil,
                purchasePrice:         priceVal,
                purchaseCurrency:      hasPurchaseInfo && !purchaseCurrency.isEmpty ? purchaseCurrency : nil,
                status:                status
            )
            newBook.coverImageData = coverImageData
            newBook.isbn           = isbn.isEmpty ? nil : isbn
            modelContext.insert(newBook)

        case .edit(let book):
            book.coverImageData      = coverImageData
            book.status              = status
            book.title               = cleanTitle
            book.authors             = authors.isEmpty ? ["Bilinmiyor"] : authors
            book.categories          = categories.isEmpty ? nil : categories
            book.genre               = categories.first
            book.tags                = tags.isEmpty        ? nil : tags
            book.translators         = translators.isEmpty ? nil : translators
            book.series              = series.isEmpty      ? nil : series
            book.seriesNumber        = seriesNumber.isEmpty ? nil : seriesNumber
            book.languages           = languages.isEmpty   ? nil : languages
            book.publisher           = publisherVal
            book.publicationPlace    = publicationPlace.isEmpty ? nil : publicationPlace
            book.publishedDate         = pubDateStr
            book.originalPublishedDate = origDateStr
            book.pageCount           = Int(totalPages)
            book.isbn                = isbn.isEmpty ? nil : isbn
            book.purchaseDate        = hasPurchaseInfo ? purchaseDate : nil
            book.purchasePrice       = priceVal
            book.purchaseCurrency    = hasPurchaseInfo && !purchaseCurrency.isEmpty ? purchaseCurrency : nil
        }
    }
}
