//
//  BookDetailView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

// MARK: - Main View

struct BookDetailView: View {
    @Bindable var book: Book
    @Query(sort: \LibraryList.name) private var allLists: [LibraryList]
    @State private var showEditSheet = false
    @State private var showOCRScanner = false
    @State private var showReadingSession = false
    @State private var showBookShareSheet = false
    @State private var selectedQuoteForShare: BookQuote? = nil
    @State private var isEditingNotes = false
    @State private var notesText = ""
    @State private var pageInput = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                
                // MARK: - Hero Cover Art
                VStack(spacing: 16) {
                    BookCoverView(
                        book: book,
                        width: 160,
                        height: 240,
                        cornerRadius: 8,
                        shadowRadius: 24,
                        shadowY: 12
                    )

                    // Title & Authors
                    VStack(spacing: 6) {
                        Text(book.title)
                            .font(.title2)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.primary)
                            .padding(.horizontal)

                        if !book.authors.isEmpty {
                            Text(book.authors.joined(separator: ", "))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        
                        StarRatingView(rating: Binding(
                            get: { book.rating ?? 0 },
                            set: { book.rating = $0 == book.rating ? nil : $0 }
                        ))
                        .padding(.top, 4)
                    }
                }
                .padding(.top, 24)

                // MARK: - App Store Style Meta Stats
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 24) {
                        Spacer(minLength: 8)
                        if let date = book.publishedDate {
                            MetaStatBox(title: "YAYIN", value: String(date.prefix(4)))
                        }
                        if let genre = book.genre ?? book.categories?.first {
                            MetaStatBox(title: "TÜR", value: genre)
                        }
                        if let pages = book.pageCount {
                            MetaStatBox(title: "SAYFA", value: "\(pages)")
                        }
                        if let publisher = book.publisher {
                            MetaStatBox(title: "YAYINEVİ", value: publisher)
                        }
                        Spacer(minLength: 8)
                    }
                }
                
                // MARK: - Content Cards
                VStack(spacing: 0) {
                    
                    // Status Picker
                    Picker(LocalizedStringKey("Status"), selection: $book.status) {
                        ForEach(ReadingStatus.allCases) { status in
                            Text(LocalizedStringKey(status.rawValue)).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .padding(.top, 24)
                    .padding(.bottom, 20)
                    .onChange(of: book.status) { _, newStatus in
                        if newStatus == .read && book.finishedDate == nil {
                            book.finishedDate = Date()
                        } else if newStatus != .read {
                            book.finishedDate = nil
                        }
                    }

                    // Reading Progress
                    if book.status == .reading {
                        divider
                        readingProgressSection(totalPages: book.pageCount)
                    }

                    divider
                    listsSection
                    divider

                    if let description = book.descriptionText, !description.isEmpty {
                        descriptionSection(text: description)
                        divider
                    }

                    quotesSection
                    divider

                    notesSection
                    divider
                    detailsSection

                    Spacer(minLength: 40)
                }
                .background(Color(uiColor: .systemBackground))
                .clipShape(
                    UnevenRoundedRectangle(cornerRadii: .init(topLeading: 24, bottomLeading: 0, bottomTrailing: 0, topTrailing: 24))
                )
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .dismissKeyboardOnTap()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    showBookShareSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }

                Button("Düzenle") { showEditSheet = true }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            BookFormView(book: book)
        }
        .sheet(isPresented: $showOCRScanner) {
            OCRScannerView(
                bookTitle: book.title,
                defaultPage: book.currentPage
            ) { newQuote in
                withAnimation {
                    if book.quotes == nil { book.quotes = [] }
                    book.quotes?.append(newQuote)
                }
            }
        }
        .sheet(isPresented: $showReadingSession) {
            ReadingSessionSheet(book: book)
        }
        .sheet(isPresented: $showBookShareSheet) {
            BookShareSheet(book: book)
        }
        .sheet(item: $selectedQuoteForShare) { quote in
            QuoteShareSheet(quote: quote, book: book)
        }
        .onAppear {
            notesText = book.personalNotes ?? ""
            pageInput = book.currentPage.map { String($0) } ?? ""
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .logViewAppearance("BookDetailView")
    }

    // MARK: - Reading Progress Section
    private func readingProgressSection(totalPages: Int?) -> some View {
        let current = Double(book.currentPage ?? 0)
        let total = Double(totalPages ?? 0)
        let hasTotal = total > 0
        let progress = hasTotal ? (current / total) : 0.0

        return VStack(alignment: .leading, spacing: 14) {
            Label(LocalizedStringKey("Reading Progress"), systemImage: "book.pages")
                .font(.headline)

            if hasTotal {
                HStack {
                    ProgressView(value: progress).tint(.indigo)
                    Text("\(Int(progress * 100))%")
                        .font(.caption.bold()).foregroundStyle(.indigo)
                        .frame(width: 36, alignment: .trailing)
                }

                Slider(
                    value: Binding(
                        get: { Double(book.currentPage ?? 0) },
                        set: { newVal in
                            let page = Int(newVal)
                            book.currentPage = page
                            pageInput = String(page)
                            if page >= Int(total) {
                                withAnimation(.spring(response: 0.4)) {
                                    book.status = .read
                                    book.finishedDate = Date()
                                }
                            }
                        }
                    ),
                    in: 0...total, step: 1
                )
                .tint(.indigo)
            }

            HStack {
                TextField(LocalizedStringKey("Page"), text: $pageInput)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
                    .onChange(of: pageInput) { _, val in
                        if let n = Int(val) {
                            let tPages = totalPages ?? Int.max
                            let clamped = max(0, min(n, tPages))
                            book.currentPage = clamped
                            if hasTotal && clamped >= tPages {
                                withAnimation(.spring(response: 0.4)) {
                                    book.status = .read
                                    book.finishedDate = Date()
                                }
                            }
                        }
                    }
                if let tp = totalPages {
                    Text("/ \(tp) sayfalar")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            Button {
                showReadingSession = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "timer")
                    Text("Okuma Seansı Başlat")
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    LinearGradient(colors: [.indigo, .purple], startPoint: .leading, endPoint: .trailing)
                )
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(.horizontal)
        .padding(.vertical, 20)
    }

    // MARK: - Lists Section
    private var listsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(LocalizedStringKey("Lists"), systemImage: "list.bullet")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top, 20)

            if allLists.isEmpty {
                Text(LocalizedStringKey("No lists yet.")).font(.caption).foregroundStyle(.secondary).padding(.horizontal)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(allLists) { list in listToggle(for: list) }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .padding(.bottom, 20)
    }

    // MARK: - Description Section
    private func descriptionSection(text: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(LocalizedStringKey("Description"), systemImage: "text.alignleft").font(.headline)
            Text(text)
                .font(.body)
                .lineSpacing(6)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 20)
    }

    // MARK: - Quotes Section
    private var quotesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Label("Alıntılar", systemImage: "quote.opening")
                    .font(.headline)

                Spacer(minLength: 8)

                if !book.safeQuotes.isEmpty {
                    Button {
                        showOCRScanner = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "camera.viewfinder")
                            Text("Alıntı Tara")
                                .font(.subheadline.bold())
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        .foregroundStyle(.indigo)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.indigo.opacity(0.1))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)

            if book.safeQuotes.isEmpty {
                Button {
                    showOCRScanner = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "camera")
                            .font(.subheadline)
                            .foregroundStyle(.indigo)
                        Text("Kamerayla veya elle alıntı ekleyin...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Image(systemName: "plus.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.indigo)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(uiColor: .secondarySystemBackground))
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
            } else {
                VStack(spacing: 10) {
                    ForEach(book.safeQuotes) { quote in
                        QuoteCardView(
                            quote: quote,
                            bookTitle: book.title,
                            onShareVisualCard: {
                                selectedQuoteForShare = quote
                            }
                        ) {
                            withAnimation {
                                book.quotes?.removeAll(where: { $0.id == quote.id })
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 14)
    }

    // MARK: - Notes Section
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Kişisel Notlarım", systemImage: "note.text").font(.headline)
                Spacer()
                Button {
                    if isEditingNotes { book.personalNotes = notesText.isEmpty ? nil : notesText }
                    withAnimation { isEditingNotes.toggle() }
                } label: {
                    Image(systemName: isEditingNotes ? "checkmark.circle.fill" : "pencil.circle")
                        .font(.title3)
                        .foregroundStyle(isEditingNotes ? .green : .indigo)
                }
            }
            .padding(.horizontal)

            if isEditingNotes {
                TextEditor(text: $notesText)
                    .frame(minHeight: 120)
                    .padding(10)
                    .background(Color(uiColor: .secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    .toolbar {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("Bitti") {
                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                if isEditingNotes {
                                    book.personalNotes = notesText.isEmpty ? nil : notesText
                                    withAnimation { isEditingNotes = false }
                                }
                            }
                            .fontWeight(.semibold)
                        }
                    }
            } else if let notes = book.personalNotes, !notes.isEmpty {
                Text(notes)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)
                    .padding(.horizontal)
            } else {
                Text("Not eklemek için düzenle ikonuna dokunun...")
                    .font(.body)
                    .foregroundStyle(.tertiary)
                    .italic()
                    .padding(.horizontal)
            }
        }
        .padding(.vertical, 20)
    }

    // MARK: - Details Section
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label(LocalizedStringKey("Details"), systemImage: "info.circle")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top, 20)
                .padding(.bottom, 12)

            VStack(spacing: 0) {
                // MARK: Classification & People
                if let translators = book.translators, !translators.isEmpty {
                    detailRow(icon: "person.2", label: "Çevirmenler", value: translators.joined(separator: ", "))
                    Divider().padding(.leading, 50)
                }
                if let categories = book.categories, !categories.isEmpty {
                    detailRow(icon: "folder", label: "Kategoriler", value: categories.joined(separator: ", "))
                    Divider().padding(.leading, 50)
                }
                if let tags = book.tags, !tags.isEmpty {
                    detailRow(icon: "tag", label: "Etiketler", value: tags.joined(separator: ", "))
                    Divider().padding(.leading, 50)
                }
                if let series = book.series {
                    let seriesVal = [series, book.seriesNumber].compactMap { $0 }.joined(separator: " #")
                    detailRow(icon: "books.vertical", label: "Seri", value: seriesVal)
                    Divider().padding(.leading, 50)
                }

                // MARK: Publication Info
                if let publisher = book.publisher {
                    detailRow(icon: "building.2", label: "Yayınevi", value: publisher)
                    Divider().padding(.leading, 50)
                }
                if let place = book.publicationPlace {
                    detailRow(icon: "mappin.and.ellipse", label: "Basım Yeri", value: place)
                    Divider().padding(.leading, 50)
                }
                if let date = book.publishedDate {
                    detailRow(icon: "calendar", label: "Yayın Tarihi", value: date)
                    Divider().padding(.leading, 50)
                }
                if let langs = book.languages, !langs.isEmpty {
                    detailRow(icon: "globe", label: "Diller", value: langs.joined(separator: ", "))
                    Divider().padding(.leading, 50)
                }
                if let pages = book.pageCount {
                    detailRow(icon: "doc.text", label: "Sayfa Sayısı", value: "\(pages)")
                    Divider().padding(.leading, 50)
                }
                if let isbn = book.isbn {
                    detailRow(icon: "barcode", label: "ISBN", value: isbn)
                    Divider().padding(.leading, 50)
                }

                // MARK: Purchase Info
                if let pDate = book.purchaseDate {
                    detailRow(icon: "cart", label: "Satın Alma", value: pDate.appFormattedMedium)
                    Divider().padding(.leading, 50)
                }
                if let price = book.purchasePrice, let currency = book.purchaseCurrency {
                    detailRow(icon: "banknote", label: "Fiyat", value: "\(currency) \(String(format: "%.2f", price))")
                    Divider().padding(.leading, 50)
                }

                detailRow(icon: "clock", label: "Eklenme Tarihi",
                          value: book.addedDate.appFormattedMedium)
            }
            .background(Color(uiColor: .secondarySystemBackground))
            .cornerRadius(12)
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .foregroundStyle(.indigo)
                .frame(width: 24, alignment: .center)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 100, alignment: .leading)
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Helpers

    private var divider: some View { Divider().padding(.horizontal) }

    private func listToggle(for list: LibraryList) -> some View {
        let isSelected = book.lists?.contains(list) ?? false
        return Button {
            withAnimation {
                if isSelected {
                    book.lists?.removeAll(where: { $0.id == list.id })
                } else {
                    if book.lists == nil { book.lists = [] }
                    book.lists?.append(list)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                Text(list.name)
            }
            .font(.subheadline.bold())
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(isSelected ? Color.indigo : Color(uiColor: .secondarySystemBackground))
            .clipShape(Capsule())
        }
    }
}

