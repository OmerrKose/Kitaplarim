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
    @State private var isEditingNotes = false
    @State private var notesText = ""
    @State private var pageInput = ""

    // Parallax tracking (negative = scrolled down)
    @State private var scrollOffset: CGFloat = 0
    private let heroHeight: CGFloat = 380
    private let collapseThreshold: CGFloat = 240

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Invisible anchor at top — measures scroll offset
                GeometryReader { geo in
                    Color.clear
                        .preference(
                            key: ScrollOffsetKey.self,
                            value: geo.frame(in: .named("detailScroll")).minY
                        )
                }
                .frame(height: 0)

                heroHeader
                contentCard
            }
        }
        .coordinateSpace(name: "detailScroll")
        .onPreferenceChange(ScrollOffsetKey.self) { value in
            scrollOffset = value
        }
        .scrollDismissesKeyboard(.interactively)
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                miniNavbarTitle
                    .opacity(miniTitleOpacity)
                    .animation(.easeInOut(duration: 0.18), value: scrollOffset)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { showEditSheet = true }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            BookFormView(book: book)
        }
        .onAppear {
            notesText = book.personalNotes ?? ""
            pageInput = book.currentPage.map { String($0) } ?? ""
        }
    }

    // MARK: - Parallax maths

    /// Scroll distance past top (positive = scrolled down)
    private var scrolledPast: CGFloat { max(0, -scrollOffset) }

    /// 1.0 → 0.38 as user scrolls past threshold
    private var coverScale: CGFloat {
        let p = min(scrolledPast / collapseThreshold, 1.0)
        return max(0.38, 1.0 - 0.62 * p)
    }

    /// Mini title fades in after ~80% of collapseThreshold
    private var miniTitleOpacity: Double {
        let start = collapseThreshold * 0.75
        let end   = collapseThreshold * 1.0
        return Double(max(0, min((scrolledPast - start) / (end - start), 1)))
    }

    // MARK: - Mini Navbar Title

    private var miniNavbarTitle: some View {
        HStack(spacing: 8) {
            Group {
                if let data = book.coverImageData, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().aspectRatio(contentMode: .fill)
                } else if let url = book.thumbnailURL {
                    CachedAsyncImage(url: url) { img in img.resizable().aspectRatio(contentMode: .fill) }
                        placeholder: { Color.gray.opacity(0.3) }
                } else {
                    Color.gray.opacity(0.3)
                        .overlay(Image(systemName: "book.closed").foregroundStyle(.gray))
                }
            }
            .frame(width: 24, height: 36)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .shadow(radius: 2)

            Text(book.title)
                .font(.headline)
                .lineLimit(1)
        }
    }

    // MARK: - Hero Header

    private var heroHeader: some View {
        ZStack(alignment: .bottom) {
            // Blurred parallax background
            GeometryReader { geo in
                let minY = geo.frame(in: .named("detailScroll")).minY
                let stretch = max(0, minY)   // overscroll stretch upward
                let bgHeight = heroHeight + stretch

                Group {
                    if let url = book.thumbnailURL {
                        CachedAsyncImage(url: url) { img in
                            img.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: { Color.indigo.opacity(0.5) }
                    } else {
                        LinearGradient(
                            colors: [.indigo.opacity(0.8), .purple.opacity(0.5)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    }
                }
                .frame(width: geo.size.width, height: bgHeight)
                .clipped()
                .blur(radius: 24)
                .overlay(Color.black.opacity(0.42))
                .offset(y: -stretch)   // pin to top on overscroll
            }
            .frame(height: heroHeight)

            // Cover + text — cover shrinks on scroll
            VStack(spacing: 14) {
                Spacer()

                Group {
                    if let data = book.coverImageData, let ui = UIImage(data: data) {
                        Image(uiImage: ui).resizable().aspectRatio(contentMode: .fit)
                    } else if let url = book.thumbnailURL {
                        CachedAsyncImage(url: url) { img in
                            img.resizable().aspectRatio(contentMode: .fit)
                        } placeholder: {
                            RoundedRectangle(cornerRadius: 14)
                                .foregroundStyle(.white.opacity(0.15))
                                .overlay(Image(systemName: "book.closed").font(.system(size: 48)).foregroundStyle(.white.opacity(0.5)))
                        }
                    } else {
                        RoundedRectangle(cornerRadius: 14)
                            .foregroundStyle(.white.opacity(0.15))
                            .overlay(Image(systemName: "book.closed").font(.system(size: 48)).foregroundStyle(.white.opacity(0.5)))
                    }
                }
                .frame(width: 140, height: 210)
                .cornerRadius(14)
                .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
                .scaleEffect(coverScale, anchor: .top)
                .offset(y: -scrolledPast * 0.25 * (1 - coverScale) * 2)

                VStack(spacing: 5) {
                    Text(book.title)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .shadow(radius: 2)
                        .opacity(Double(coverScale))

                    if !book.authors.isEmpty {
                        Text(book.authors.joined(separator: ", "))
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .opacity(Double(coverScale))
                    }

                    StarRatingView(rating: Binding(
                        get: { book.rating ?? 0 },
                        set: { book.rating = $0 == book.rating ? nil : $0 }
                    ))
                    .padding(.top, 2)
                    .opacity(Double(coverScale))
                }
                .padding(.horizontal)
                .padding(.bottom, 36)
            }
            .frame(height: heroHeight)
        }
        .frame(height: heroHeight)
    }

    // MARK: - Content Card

    private var contentCard: some View {
        VStack(spacing: 0) {
            // Status Picker (no divider beneath)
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

            notesSection
            divider
            detailsSection

            Spacer(minLength: 48)
        }
        .background(Color(uiColor: .systemBackground))
        .cornerRadius(20)
        .padding(.top, 8)
    }

    // MARK: - Reading Progress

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
                    Text("/ \(tp) pages")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 20)
    }

    // MARK: - Lists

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

    // MARK: - Description

    private func descriptionSection(text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(LocalizedStringKey("Description"), systemImage: "text.alignleft").font(.headline)
            Text(text).font(.body).foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 20)
    }

    // MARK: - Notes

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(LocalizedStringKey("My Notes"), systemImage: "note.text").font(.headline)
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
                Text(notes).font(.body).foregroundStyle(.secondary).padding(.horizontal)
            } else {
                Text(LocalizedStringKey("Tap Edit to add a personal note..."))
                    .font(.body).foregroundStyle(.tertiary).italic().padding(.horizontal)
            }
        }
        .padding(.vertical, 20)
    }

    // MARK: - Details

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label(LocalizedStringKey("Details"), systemImage: "info.circle")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top, 20)
                .padding(.bottom, 12)

            VStack(spacing: 0) {
                // MARK: People & Classification
                if let translators = book.translators, !translators.isEmpty {
                    detailRow(icon: "person.2", label: "Translators", value: translators.joined(separator: ", "))
                    Divider().padding(.leading, 50)
                }
                if let categories = book.categories, !categories.isEmpty {
                    detailRow(icon: "folder", label: "Categories", value: categories.joined(separator: ", "))
                    Divider().padding(.leading, 50)
                } else if let genre = book.genre {
                    // Fallback to legacy genre
                    detailRow(icon: "folder", label: "Genre", value: genre)
                    Divider().padding(.leading, 50)
                }
                if let tags = book.tags, !tags.isEmpty {
                    detailRow(icon: "tag", label: "Tags", value: tags.joined(separator: ", "))
                    Divider().padding(.leading, 50)
                }
                if let series = book.series {
                    let seriesVal = [series, book.seriesNumber].compactMap { $0 }.joined(separator: " #")
                    detailRow(icon: "books.vertical", label: "Series", value: seriesVal)
                    Divider().padding(.leading, 50)
                }

                // MARK: Publication Info
                if let publisher = book.publisher {
                    detailRow(icon: "building.2", label: "Publisher", value: publisher)
                    Divider().padding(.leading, 50)
                }
                if let place = book.publicationPlace {
                    detailRow(icon: "mappin.and.ellipse", label: "Pub. Place", value: place)
                    Divider().padding(.leading, 50)
                }
                if let date = book.publishedDate {
                    detailRow(icon: "calendar", label: "Published", value: date)
                    Divider().padding(.leading, 50)
                }
                if let origDate = book.originalPublishedDate {
                    detailRow(icon: "clock.arrow.circlepath", label: "Orig. Pub.", value: origDate)
                    Divider().padding(.leading, 50)
                }
                if let langs = book.languages, !langs.isEmpty {
                    detailRow(icon: "globe", label: "Languages", value: langs.joined(separator: ", "))
                    Divider().padding(.leading, 50)
                }
                if let pages = book.pageCount {
                    detailRow(icon: "doc.text", label: "Pages", value: "\(pages)")
                    Divider().padding(.leading, 50)
                }
                if let isbn = book.isbn {
                    detailRow(icon: "barcode", label: "ISBN", value: isbn)
                    Divider().padding(.leading, 50)
                }

                // MARK: Purchase Info
                if let pDate = book.purchaseDate {
                    detailRow(icon: "cart", label: "Purchased", value: pDate.formatted(Date.FormatStyle().day().month(.wide).year()))
                    Divider().padding(.leading, 50)
                }
                if let price = book.purchasePrice, let currency = book.purchaseCurrency {
                    detailRow(icon: "banknote", label: "Price", value: "\(currency) \(String(format: "%.2f", price))")
                    Divider().padding(.leading, 50)
                }

                detailRow(icon: "clock", label: "Added",
                          value: book.addedDate.formatted(Date.FormatStyle().day().month(.wide).year()))
            }
            .background(Color(uiColor: .secondarySystemBackground))
            .cornerRadius(12)
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundStyle(.indigo).frame(width: 22, alignment: .center)
            Text(LocalizedStringKey(label)).foregroundStyle(.secondary).frame(width: 100, alignment: .leading)
            Text(value).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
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

// MARK: - Scroll Offset Preference Key

private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}
