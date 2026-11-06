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

struct BookFormView: View {

    // MARK: - Mode

    private enum Mode {
        case add
        case edit(Book)
    }

    private let mode: Mode

    private var initialThumbnailURL: URL? {
        if case .edit(let book) = mode { return book.thumbnailURL }
        return nil
    }

    /// Add mode – empty form, inserts a new Book on save.
    init() { mode = .add }

    /// Edit mode – pre-fills form from the given book, updates it on save.
    init(book: Book) { mode = .edit(book) }

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss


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

    // Satın alma & Ek bilgiler
    @State private var purchaseDate: Date? = nil
    @State private var purchasePrice = ""
    @State private var purchaseCurrency = ""

    // Kademeli gösterim (Progressive Disclosure)
    @State private var isAdditionalInfoExpanded = false
    // MARK: - Suggestion lists

    @State private var allAuthors:     [String] = []
    @State private var allTranslators: [String] = []
    @State private var allCategories:  [String] = []
    @State private var allTags:        [String] = []
    @State private var allPublishers:  [String] = []
    @State private var allLanguages:   [String] = []

    private func loadSuggestions() async {
        var descriptor = FetchDescriptor<Book>()
        descriptor.propertiesToFetch = [
            \.authors,
            \.translators,
            \.categories,
            \.genre,
            \.tags,
            \.publisher,
            \.languages
        ]
        guard let books = try? modelContext.fetch(descriptor) else { return }

        var authorsSet = Set<String>()
        var translatorsSet = Set<String>()
        var categoriesSet = Set<String>()
        var tagsSet = Set<String>()
        var publishersSet = Set<String>()
        var languagesSet = Set<String>()

        for book in books {
            authorsSet.formUnion(book.authors)
            if let translators = book.translators { translatorsSet.formUnion(translators) }
            if let cats = book.categories { categoriesSet.formUnion(cats) }
            if let genre = book.genre, !genre.isEmpty { categoriesSet.insert(genre) }
            if let tags = book.tags { tagsSet.formUnion(tags) }
            if let pub = book.publisher, !pub.isEmpty { publishersSet.insert(pub) }
            if let langs = book.languages { languagesSet.formUnion(langs) }
        }

        allAuthors = authorsSet.sorted()
        allTranslators = translatorsSet.sorted()
        allCategories = categoriesSet.sorted()
        allTags = tagsSet.sorted()
        allPublishers = publishersSet.sorted()
        allLanguages = languagesSet.sorted()
    }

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
                headerSection
                statusSection
                infoSection
                publicationSection
                additionalInfoSection
            }
            .scrollDismissesKeyboard(.interactively)
            .dismissKeyboardOnTap()
            .navigationTitle(navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save(); dismiss() }
                        .buttonStyle(.borderedProminent)
                        .tint(AppColors.primaryFill)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: populateIfEditing)
            .onChange(of: selectedPhoto) { _, newValue in
                Task {
                    if let data = try? await newValue?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data),
                       uiImage.isValidCoverImage,
                       let compressed = uiImage.jpegData(compressionQuality: 0.7) {
                        await MainActor.run { coverImageData = compressed }
                    }
                }
            }
            .logViewAppearance("BookFormView")
            .task {
                await loadSuggestions()
            }
        }
    }

    // ──────────────────────────────────────────────────────────
    // MARK: - Sections
    // ──────────────────────────────────────────────────────────

    private var headerSection: some View {
        Section {
            VStack(spacing: 14) {
                // Centered Hero Cover with Spine Effect & soft shadow
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                        .fill(AppColors.primary.opacity(0.10))
                        .frame(width: 138, height: 202)
                        .blur(radius: 14)
                        .offset(y: 6)

                    BookCoverView(
                        imageData: coverImageData,
                        thumbnailURL: initialThumbnailURL,
                        width: 130,
                        height: 195,
                        cornerRadius: 2,
                        shadowRadius: 10,
                        shadowY: 5,
                        statusRibbon: status
                    )
                }
                .padding(.top, 4)

                // Photo actions
                HStack(spacing: 12) {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label(
                            coverImageData == nil ? "Kapak Ekle" : "Kapağı Değiştir",
                            systemImage: "photo.on.rectangle.angled"
                        )
                        .font(AppTypography.subheadlineBold)
                    }
                    .buttonStyle(.bordered)
                    .tint(AppColors.accent)

                    if coverImageData != nil {
                        Button(role: .destructive) {
                            coverImageData = nil
                            selectedPhoto = nil
                        } label: {
                            Label("Kaldır", systemImage: "trash")
                                .font(AppTypography.subheadline)
                        }
                        .buttonStyle(.bordered)
                    }
                }

                // Serif Title Field styled like detail header
                VStack(spacing: 4) {
                    TextField("Kitap Başlığı", text: $title, axis: .vertical)
                        .font(AppTypography.display)
                        .multilineTextAlignment(.center)
                        .lineLimit(1...3)
                        .foregroundStyle(AppColors.primaryText)
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                                .fill(AppColors.secondarySurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                                .strokeBorder(AppColors.border, lineWidth: 0.75)
                        )
                }
                .padding(.horizontal, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }

    private var statusSection: some View {
        Section {
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                ForEach(ReadingStatus.allCases) { s in
                    let isSelected = status == s
                    Button {
                        status = s
                        HapticManager.selection()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: s.icon)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(isSelected ? s.color : AppColors.textTertiary)

                            Text(s.localizedKey)
                                .font(AppTypography.subheadlineBold)
                                .foregroundStyle(isSelected ? AppColors.textPrimary : AppColors.textSecondary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                                .multilineTextAlignment(.leading)

                            Spacer(minLength: 0)

                            if isSelected {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(s.color)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                                .fill(isSelected ? s.color.opacity(0.12) : AppColors.secondarySurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                                .strokeBorder(
                                    isSelected ? s.color : AppColors.border,
                                    lineWidth: isSelected ? 1.5 : 0.75
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(s.localizedTitle)
                    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                }
            }
            .padding(.vertical, 4)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        } header: {
            formSectionHeader("Okuma Durumu")
        }
    }

    private var infoSection: some View {
        Section {
            TokenInputField(title: "Yazar(lar)", placeholder: "Yazar ekle...",
                            tokens: $authors, suggestions: allAuthors, icon: "person.fill")
            FormTextFieldRow(icon: "doc.text", label: "Sayfa Sayısı", text: $totalPages,
                             placeholder: "0", keyboardType: .numberPad)
        } header: {
            formSectionHeader("Temel Bilgiler")
        }
    }

    private var publicationSection: some View {
        Section {
            TokenInputField(title: "Yayınevi", placeholder: "Yayınevi ekle...",
                            tokens: $publishers, suggestions: allPublishers, icon: "building.2")

            TokenInputField(title: "Kategoriler", placeholder: "Kategori ekle...",
                            tokens: $categories, suggestions: allCategories, icon: "folder")

            optionalDateRow(
                icon: "calendar",
                label: "Yayın Tarihi",
                date: $publishedDate
            )

            FormTextFieldRow(icon: "barcode", label: "ISBN", text: $isbn, placeholder: "ISBN-10 veya 13")
        } header: {
            formSectionHeader("Yayın ve Kategori")
        }
    }

    private var additionalInfoSection: some View {
        Section {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    isAdditionalInfoExpanded.toggle()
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
                        .rotationEffect(.degrees(isAdditionalInfoExpanded ? 90 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Ek Bilgiler")
            .accessibilityValue(isAdditionalInfoExpanded ? "Genişletildi" : "Daraltıldı")
            .accessibilityAddTraits(.isButton)

            if isAdditionalInfoExpanded {
                FormTextFieldRow(icon: "books.vertical", label: "Seri", text: $series, placeholder: "Seri adı")
                FormTextFieldRow(icon: "number", label: "Cilt / Sıra", text: $seriesNumber, placeholder: "Cilt / numara (örn. 2 veya 2.5)")
                TokenInputField(title: "Çevirmenler", placeholder: "Çevirmen ekle...",
                                tokens: $translators, suggestions: allTranslators, icon: "person.2")
                TokenInputField(title: "Diller", placeholder: "Dil ekle...",
                                tokens: $languages, suggestions: allLanguages, icon: "globe")
                TokenInputField(title: "Etiketler", placeholder: "Etiket ekle...",
                                tokens: $tags, suggestions: allTags, icon: "tag")
                FormTextFieldRow(icon: "mappin.and.ellipse", label: "Yayın Yeri",
                                 text: $publicationPlace, placeholder: "Şehir, Ülke")
                optionalDateRow(
                    icon: "clock.arrow.circlepath",
                    label: "İlk Yayın Tarihi",
                    date: $originalPublishedDate
                )
                optionalDateRow(
                    icon: "cart.badge.plus",
                    label: "Satın Alma Tarihi",
                    date: $purchaseDate
                )
                FormTextFieldRow(icon: "banknote", label: "Fiyat",
                                 text: $purchasePrice, placeholder: "0,00", keyboardType: .decimalPad)
                FormTextFieldRow(icon: "dollarsign.circle", label: "Para Birimi",
                                 text: $purchaseCurrency, placeholder: "USD, TRY...")
            }
        }
    }
    // ──────────────────────────────────────────────────────────
    // MARK: - Helpers
    // ──────────────────────────────────────────────────────────

    private func formSectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.system(.headline, design: .serif).weight(.semibold))
            .foregroundStyle(AppColors.primaryText)
            .textCase(nil)
    }

    private var hasAdditionalInfoValues: Bool {
        !series.trimmingCharacters(in: .whitespaces).isEmpty ||
        !seriesNumber.trimmingCharacters(in: .whitespaces).isEmpty ||
        !translators.isEmpty ||
        !languages.isEmpty ||
        !tags.isEmpty ||
        !publicationPlace.trimmingCharacters(in: .whitespaces).isEmpty ||
        originalPublishedDate != nil ||
        purchaseDate != nil ||
        !purchasePrice.trimmingCharacters(in: .whitespaces).isEmpty ||
        !purchaseCurrency.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Her zaman görünür tarih satırı: sol ikon+etiket, sağda compact DatePicker.
    /// Sağ tarafta küçük "✕" butonu ile temizlenir (nil → boş bırakıldı anlamı).
    @ViewBuilder
    private func optionalDateRow(icon: String, label: String, date: Binding<Date?>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(AppColors.accent)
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
                        .foregroundStyle(AppColors.accent)
                }
                .buttonStyle(.plain)
            }
        }
    }


    // ──────────────────────────────────────────────────────────
    // MARK: - Populate (edit mode only)
    // ──────────────────────────────────────────────────────────

    private func populateIfEditing() {
        guard case .edit(let book) = mode else { return }

        if let data = book.coverImageData, let uiImage = UIImage(data: data), uiImage.isValidCoverImage {
            coverImageData = data
        } else {
            coverImageData = nil
        }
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
            publishedDate = AppDateFormatters.parseDateString(str)
        }
        if let str = book.originalPublishedDate, !str.isEmpty {
            originalPublishedDate = AppDateFormatters.parseDateString(str)
        }

        if let pDate = book.purchaseDate {
            purchaseDate     = pDate
            purchasePrice    = book.purchasePrice.map { String(format: "%.2f", $0) } ?? ""
            purchaseCurrency = book.purchaseCurrency ?? ""
        } else {
            if let price = book.purchasePrice {
                purchasePrice = String(format: "%.2f", price)
            }
            purchaseCurrency = book.purchaseCurrency ?? ""
        }

        // Auto-expand additional info if any field has content
        if hasAdditionalInfoValues {
            isAdditionalInfoExpanded = true
        }
    }

    // ──────────────────────────────────────────────────────────
    // MARK: - Save
    // ──────────────────────────────────────────────────────────

    private func save() {
        let cleanTitle    = title.trimmingCharacters(in: .whitespaces)
        let publisherVal  = publishers.first.flatMap { $0.isEmpty ? nil : $0 }
        let pubDateStr    = publishedDate.map { AppDateFormatters.isoDate.string(from: $0) }
        let origDateStr   = originalPublishedDate.map { AppDateFormatters.isoDate.string(from: $0) }
        let cleanPrice    = purchasePrice.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        let priceVal      = Double(cleanPrice)
        let cleanCurrency = purchaseCurrency.trimmingCharacters(in: .whitespaces)
        let hasPurchase   = purchaseDate != nil || priceVal != nil || !cleanCurrency.isEmpty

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
                purchaseDate:          hasPurchase ? purchaseDate : nil,
                purchasePrice:         priceVal,
                purchaseCurrency:      (hasPurchase && !cleanCurrency.isEmpty) ? cleanCurrency : nil,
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
            book.purchaseDate        = hasPurchase ? purchaseDate : nil
            book.purchasePrice       = priceVal
            book.purchaseCurrency    = (hasPurchase && !cleanCurrency.isEmpty) ? cleanCurrency : nil
            book.updatedAt           = Date()
        }
    }
}
