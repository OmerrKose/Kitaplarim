//
//  LibraryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import VisionKit
import AVFoundation

// MARK: - Modular Dashboard Sections
enum HomeDashboardSection: String, CaseIterable, Identifiable, Codable {
    case currentlyReading = "currentlyReading"
    case readingGoals = "readingGoals"
    case categoryLibrary = "categoryLibrary"
    case featuredQuote = "featuredQuote"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .currentlyReading: return "Şu An Okunanlar"
        case .readingGoals: return "Okuma Hedefi & Sayfa Özeti"
        case .categoryLibrary: return "Kütüphane Kitapları & Kategoriler"
        case .featuredQuote: return "Öne Çıkan Alıntı"
        }
    }

    var icon: String {
        switch self {
        case .currentlyReading: return "book.pages.fill"
        case .readingGoals: return "chart.bar.fill"
        case .categoryLibrary: return "books.vertical.fill"
        case .featuredQuote: return "quote.opening"
        }
    }
}

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.addedDate, order: .reverse) private var books: [Book]
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("readingGoal2026") private var readingGoal: Int = 20

    // Dashboard Customization Toggles
    @AppStorage("showHomeReadingHero") private var showHomeReadingHero: Bool = true
    @AppStorage("showHomeGoalCard") private var showHomeGoalCard: Bool = true
    @AppStorage("showHomeCategoryLibrary") private var showHomeCategoryLibrary: Bool = true
    @AppStorage("showHomeQuoteCard") private var showHomeQuoteCard: Bool = true
    @AppStorage("homeSectionOrderJson") private var sectionOrderJson: String = ""

    @State private var viewModel = LibraryViewModel()
    @State private var statsVM = StatisticsViewModel()

    @State private var showSearchSheet = false
    @State private var showScannerSheet = false
    @State private var showManualEntry = false
    @State private var scannerVM = ScannerViewModel()
    @State private var showScannedList = false
    @State private var showCameraDeniedAlert = false
    @State private var showCustomizeSheet = false
    @State private var showReadingGoalsSheet = false
    @State private var showDetailedAnalytics = false

    // Quick active session sheet
    @State private var activeReadingBookForSession: Book? = nil

    // Drag-and-drop state (grid)
    @State private var targetedBookID: UUID? = nil

    // Context menu navigation
    @State private var contextBookToDetail: Book? = nil
    @State private var contextBookToEdit: Book? = nil

    private var currentlyReadingBooks: [Book] {
        books.filter { $0.status == .reading }
    }

    private var allQuotes: [(quote: BookQuote, book: Book)] {
        books.flatMap { book in
            book.safeQuotes.map { (quote: $0, book: book) }
        }
    }

    private var dashboardSections: [HomeDashboardSection] {
        getSections()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {

                    // Render sections dynamically according to customized order
                    ForEach(dashboardSections) { section in
                        switch section {
                        case .currentlyReading:
                            if showHomeReadingHero && !currentlyReadingBooks.isEmpty && viewModel.searchText.isEmpty && viewModel.groupingMode == .all {
                                currentlyReadingHeroSection
                            }

                        case .readingGoals:
                            if showHomeGoalCard && !books.isEmpty && viewModel.searchText.isEmpty && viewModel.groupingMode == .all {
                                readingGoalMiniCard
                            }

                        case .categoryLibrary:
                            if showHomeCategoryLibrary && !books.isEmpty {
                                categoryPickerSection
                                libraryContentSection
                            }

                        case .featuredQuote:
                            if showHomeQuoteCard && !allQuotes.isEmpty && viewModel.searchText.isEmpty && viewModel.groupingMode == .all {
                                featuredQuoteCard
                            }
                        }
                    }

                    // Bottom Customization Button
                    if !books.isEmpty && viewModel.searchText.isEmpty {
                        customizeButtonFooter
                    }

                    Spacer(minLength: 20)

                }
                .padding(.vertical, 10)
            }
            .background(Color(.systemGroupedBackground))
            .searchable(text: $viewModel.searchText, prompt: "Başlık, yazar veya yayınevi ara...")
            .navigationDestination(item: $contextBookToDetail) { book in
                BookDetailView(book: book)
            }
            .navigationDestination(item: $contextBookToEdit) { book in
                BookFormView(book: book)
            }
            .navigationTitle(profileName.isEmpty ? "Kitaplığım" : profileName)
            .toolbar {
                // MARK: - Leading: Pure Filter & Sort Menu
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Section("Duruma Göre Filtrele") {
                            Picker("Durum", selection: $viewModel.selectedStatus) {
                                Text("Tümü").tag(nil as ReadingStatus?)
                                ForEach(ReadingStatus.allCases) { status in
                                    Text(LocalizedStringKey(status.rawValue)).tag(status as ReadingStatus?)
                                }
                            }
                        }

                        if !viewModel.availableGenres(from: books).isEmpty {
                            Section("Türe Göre Filtrele") {
                                Picker("Tür", selection: $viewModel.selectedGenre) {
                                    Text("Tümü").tag(nil as String?)
                                    ForEach(viewModel.availableGenres(from: books), id: \.self) { genre in
                                        Text(genre).tag(genre as String?)
                                    }
                                }
                            }
                        }

                        Section("Sıralama") {
                            Picker("Sırala", selection: $viewModel.sortOption) {
                                ForEach(LibraryViewModel.SortOption.allCases, id: \.self) { option in
                                    Text(LocalizedStringKey(option.rawValue)).tag(option)
                                }
                            }
                        }
                    } label: {
                        let isActive = viewModel.isFiltered
                        Label("Filtre", systemImage: isActive
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(isActive ? AnyShapeStyle(.indigo) : AnyShapeStyle(.primary))
                    }
                }

                // MARK: - Trailing: Only 2 Buttons (Display Mode Switcher & Add Book)
                ToolbarItemGroup(placement: .topBarTrailing) {
                    // View Mode Switcher Menu
                    Menu {
                        ForEach(LibraryViewModel.DisplayMode.allCases) { mode in
                            Button {
                                withAnimation(.spring(response: 0.25)) {
                                    viewModel.displayMode = mode
                                }
                            } label: {
                                HStack {
                                    Text(mode.rawValue)
                                    Spacer()
                                    Image(systemName: mode.icon)
                                    if viewModel.displayMode == mode {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        Image(systemName: viewModel.displayMode.icon)
                    }
                    .disabled(viewModel.groupingMode != .all)

                    // Add Book Menu
                    Menu {
                        Button { showSearchSheet = true } label: {
                            Label("Kitap Ara", systemImage: "magnifyingglass")
                        }
                        Button { requestCameraAndOpenScanner() } label: {
                            Label("Barkod Tara", systemImage: "barcode.viewfinder")
                        }
                        Button { showManualEntry = true } label: {
                            Label("Manuel Ekle", systemImage: "square.and.pencil")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .overlay {
                if books.isEmpty {
                    ContentUnavailableView {
                        Label {
                            Text("Kütüphaneniz Henüz Boş")
                        } icon: {
                            Image(systemName: "books.vertical.fill")
                                .font(.system(size: 56))
                                .foregroundStyle(.tertiary)
                        }
                    } description: {
                        Text("Arama yaparak, barkod tarayarak veya manuel kitap ekleyebilirsiniz.")
                    } actions: {
                        Button { showSearchSheet = true } label: {
                            Text("Kitap Ekle")
                                .font(.headline)
                                .padding(.horizontal, 20).padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.indigo)
                    }
                } else if viewModel.filteredBooks(books).isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                }
            }
            .sheet(isPresented: $showSearchSheet) {
                NavigationStack { BookSearchView(isSheet: true) }
            }
            .sheet(isPresented: $showScannerSheet) { scannerSheet }
            .sheet(isPresented: $showScannedList) {
                ScannedBooksView(viewModel: scannerVM) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showScannerSheet = true }
                }
            }
            .sheet(isPresented: $showManualEntry) { BookFormView() }
            .sheet(isPresented: $showCustomizeSheet) { CustomizeDashboardSheetView() }
            .sheet(isPresented: $showDetailedAnalytics) { DetailedAnalyticsSheet() }
            .sheet(isPresented: $showReadingGoalsSheet) { ReadingGoalsDashboardView() }
            .sheet(item: $activeReadingBookForSession) { book in
                ReadingSessionSheet(book: book)
            }
            .cameraPermissionAlert(isPresented: $showCameraDeniedAlert)
            .onAppear {
                statsVM.update(from: books)
            }
            .onChange(of: books.map { "\($0.id)-\($0.currentPage ?? 0)-\($0.status.rawValue)" }) { _, _ in
                statsVM.update(from: books)
            }
            .logViewAppearance("LibraryView")
        }
    }

    // MARK: - 1. Şu An Okunanlar Hero Section
    private var currentlyReadingHeroSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Şu An Okunanlar", systemImage: "book.pages.fill")
                    .font(.headline)
                    .foregroundStyle(.indigo)
                Spacer()
                Text("\(currentlyReadingBooks.count) Kitap")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(currentlyReadingBooks) { book in
                        NavigationLink(destination: BookDetailView(book: book)) {
                            currentlyReadingCard(book: book)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func currentlyReadingCard(book: Book) -> some View {
        let total = book.pageCount ?? 0
        let current = book.currentPage ?? 0
        let ratio = total > 0 ? min(1.0, Double(current) / Double(total)) : 0.0
        let percent = Int(ratio * 100)
        let progressColor = Color.readingProgressColor(for: ratio)

        return HStack(spacing: 14) {
            BookCoverView(book: book, width: 64, height: 94, cornerRadius: 8, shadowRadius: 8)

            VStack(alignment: .leading, spacing: 6) {
                Text(book.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                if let author = book.authors.first {
                    Text(author)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                // Progress
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        ProgressView(value: ratio).tint(progressColor)
                        Text("%\(percent)")
                            .font(.caption2.bold())
                            .foregroundStyle(progressColor)
                    }
                    Text("\(current) / \(total > 0 ? "\(total)" : "?") sayfa")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }

                // Action buttons
                HStack(spacing: 8) {
                    Button {
                        activeReadingBookForSession = book
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "timer")
                            Text("Okumaya Başla")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.indigo)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        let maxPages = book.pageCount ?? 9999
                        let newP = min(maxPages, (book.currentPage ?? 0) + 10)
                        withAnimation {
                            book.currentPage = newP
                            if let tp = book.pageCount, newP >= tp {
                                book.status = .read
                                book.finishedDate = Date()
                            }
                            try? modelContext.save()
                        }
                        HapticManager.impact(.light)
                    } label: {
                        Text("+10 sf")
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color.indigo.opacity(0.12))
                            .foregroundStyle(.indigo)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: 200, alignment: .leading)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }

    // MARK: - 2. Okuma Hedefi & Sayfa Mini Kartı
    private var readingGoalMiniCard: some View {
        Button {
            showDetailedAnalytics = true
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color.indigo.opacity(0.15), lineWidth: 6)
                        .frame(width: 52, height: 52)
                    let currentYearRead = statsVM.currentYearFinishedBooks
                    let goalRatio = readingGoal > 0 ? min(1.0, Double(currentYearRead) / Double(readingGoal)) : 0.0
                    Circle()
                        .trim(from: 0, to: goalRatio)
                        .stroke(Color.indigo, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 52, height: 52)

                    Text("\(Int(goalRatio * 100))%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.indigo)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("2026 Okuma Hedefi")
                            .font(.subheadline.bold())
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundStyle(.tertiary)
                    }

                    Text("\(statsVM.currentYearFinishedBooks) / \(readingGoal) Kitap • \(statsVM.totalPagesRead) Toplam Sayfa")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
            .padding(.horizontal, 16)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 3. Büyük Kategori & Filtreleme Çipleri (Min 44pt height)
    private var categoryPickerSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(LibraryViewModel.GroupingMode.allCases) { mode in
                    let isSelected = viewModel.groupingMode == mode
                    Button {
                        withAnimation(.spring(response: 0.25)) {
                            viewModel.groupingMode = mode
                        }
                        HapticManager.selection()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: modeIcon(for: mode))
                                .font(.subheadline)
                            Text(mode.rawValue)
                                .font(.subheadline.bold())
                            if mode == .all {
                                Text("\(books.count)")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(isSelected ? Color.white.opacity(0.25) : Color.indigo.opacity(0.12))
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 44)
                        .background(
                            isSelected ? Color.indigo : Color(.secondarySystemGroupedBackground)
                        )
                        .foregroundStyle(isSelected ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(isSelected ? Color.clear : Color(.separator).opacity(0.6), lineWidth: 1)
                        )
                        .shadow(color: isSelected ? .indigo.opacity(0.3) : .clear, radius: 6, x: 0, y: 3)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func modeIcon(for mode: LibraryViewModel.GroupingMode) -> String {
        switch mode {
        case .all: return "books.vertical.fill"
        case .byAuthor: return "person.2.fill"
        case .byPublisher: return "building.2.fill"
        case .byCategory: return "folder.fill"
        }
    }

    // MARK: - 4. Kütüphane Kitapları İçerik Bölümü
    @ViewBuilder
    private var libraryContentSection: some View {
        Group {
            if viewModel.groupingMode != .all {
                groupedSectionsView
            } else {
                switch viewModel.displayMode {
                case .list:
                    scrollListView
                case .grid:
                    scrollGridView
                case .covers:
                    scrollCoversView
                }
            }
        }
    }

    // MARK: - 4.1 Liste Görünümü (In-Row Progress)
    private var scrollListView: some View {
        VStack(spacing: 0) {
            let filtered = viewModel.filteredBooks(books)
            ForEach(Array(filtered.enumerated()), id: \.element.id) { index, book in
                NavigationLink(destination: BookDetailView(book: book)) {
                    LibraryBookRow(book: book, searchText: viewModel.searchText)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button { contextBookToDetail = book } label: {
                        Label("Detayları Gör", systemImage: "book")
                    }
                    Button { contextBookToEdit = book } label: {
                        Label("Düzenle", systemImage: "pencil")
                    }
                    Divider()
                    Button(role: .destructive) {
                        modelContext.delete(book)
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                }

                if index < filtered.count - 1 {
                    Divider().padding(.leading, 84).padding(.trailing, 16)
                }
            }
        }
        .padding(.vertical, 6)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal, 16)
    }

    // MARK: - 4.2 Kart Izgarası (Grid View)
    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var scrollGridView: some View {
        LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 14) {
            ForEach(viewModel.filteredBooks(books)) { book in
                NavigationLink(destination: BookDetailView(book: book)) {
                    LibraryBookCard(book: book)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .scaleEffect(targetedBookID == book.id ? 1.05 : 1.0)
                        .shadow(color: targetedBookID == book.id ? .indigo.opacity(0.4) : .clear,
                                radius: targetedBookID == book.id ? 8 : 0)
                        .animation(.spring(response: 0.2), value: targetedBookID)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button { contextBookToDetail = book } label: {
                        Label("Detayları Gör", systemImage: "book")
                    }
                    Button { contextBookToEdit = book } label: {
                        Label("Düzenle", systemImage: "pencil")
                    }
                    Divider()
                    Button(role: .destructive) {
                        modelContext.delete(book)
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - 4.3 Sadece Kapaklar (Pure Covers Virtual Shelf)
    private var scrollCoversView: some View {
        LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 14) {
            ForEach(viewModel.filteredBooks(books)) { book in
                NavigationLink(destination: BookDetailView(book: book)) {
                    ZStack(alignment: .bottomTrailing) {
                        BookCoverView(
                            book: book,
                            width: 104,
                            height: 156,
                            cornerRadius: 8,
                            shadowRadius: 10,
                            shadowY: 5
                        )

                        if book.status == .reading, let total = book.pageCount, let curr = book.currentPage, total > 0 {
                            let ratio = min(1.0, Double(curr) / Double(total))
                            let color = Color.readingProgressColor(for: ratio)
                            Text("%\(Int(ratio * 100))")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(color)
                                .clipShape(Capsule())
                                .padding(6)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button { contextBookToDetail = book } label: {
                        Label("Detayları Gör", systemImage: "book")
                    }
                    Button { contextBookToEdit = book } label: {
                        Label("Düzenle", systemImage: "pencil")
                    }
                    Divider()
                    Button(role: .destructive) {
                        modelContext.delete(book)
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Gruplanmış Görünüm (Author, Publisher, Category)
    private var currentGroupedData: [(title: String, books: [Book])] {
        switch viewModel.groupingMode {
        case .byAuthor:
            return viewModel.groupedByAuthor(books)
        case .byPublisher:
            return viewModel.groupedByPublisher(books)
        case .byCategory:
            return viewModel.groupedByCategory(books)
        case .all:
            return []
        }
    }

    private var groupedSectionsView: some View {
        VStack(spacing: 16) {
            ForEach(currentGroupedData, id: \.title) { group in
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(group.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Text("\(group.books.count) kitap")
                            .font(.caption.bold())
                            .foregroundStyle(.indigo)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)

                    Divider().padding(.horizontal, 16)

                    ForEach(Array(group.books.enumerated()), id: \.element.id) { index, book in
                        NavigationLink(destination: BookDetailView(book: book)) {
                            LibraryBookRow(book: book, searchText: viewModel.searchText)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)

                        if index < group.books.count - 1 {
                            Divider().padding(.leading, 84).padding(.trailing, 16)
                        }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - 5. Günün Alıntısı Kartı (Featured Quote)
    private var featuredQuoteCard: some View {
        let first = allQuotes.first
        return Group {
            if let item = first {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("Öne Çıkan Alıntı", systemImage: "quote.opening")
                            .font(.caption.bold())
                            .foregroundStyle(.indigo)
                        Spacer()
                    }

                    Text("“\(item.quote.text)”")
                        .font(.subheadline)
                        .italic()
                        .foregroundStyle(.primary)
                        .lineLimit(3)

                    HStack {
                        Text(item.book.title)
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                        Spacer()
                        if let p = item.quote.pageNumber {
                            Text("sf. \(p)")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - Bottom Customization Button Footer
    private var customizeButtonFooter: some View {
        Button {
            showCustomizeSheet = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "slider.horizontal.3")
                Text("Ana Sayfayı Özelleştir")
            }
            .font(.subheadline.bold())
            .foregroundStyle(.secondary)
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(Color(.separator).opacity(0.5), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .padding(.top, 8)
    }

    // MARK: - Helpers for Section Ordering
    private func getSections() -> [HomeDashboardSection] {
        if let data = sectionOrderJson.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([HomeDashboardSection].self, from: data),
           !decoded.isEmpty {
            return decoded
        }
        return HomeDashboardSection.allCases
    }

    // MARK: - Scanner Sheet
    @ViewBuilder
    private var scannerSheet: some View {
        if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
            ScannerSheetView(
                viewModel: scannerVM,
                isScanning: $showScannerSheet,
                onShowScannedList: {
                    showScannerSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showScannedList = true }
                },
                onDismiss: { showScannerSheet = false }
            )
        } else {
            Text("Kamera erişimi mevcut değil veya desteklenmiyor.")
        }
    }

    private func requestCameraAndOpenScanner() {
        CameraPermissionHelper.requestCameraAccess(
            onAuthorized: { showScannerSheet = true },
            onDenied: { showCameraDeniedAlert = true }
        )
    }
}

// MARK: - Customize Dashboard Sheet with Section Reordering & Toggles
struct CustomizeDashboardSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("showHomeReadingHero") private var showHomeReadingHero: Bool = true
    @AppStorage("showHomeGoalCard") private var showHomeGoalCard: Bool = true
    @AppStorage("showHomeCategoryLibrary") private var showHomeCategoryLibrary: Bool = true
    @AppStorage("showHomeQuoteCard") private var showHomeQuoteCard: Bool = true
    @AppStorage("homeSectionOrderJson") private var sectionOrderJson: String = ""

    @State private var sections: [HomeDashboardSection] = []

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(sections) { section in
                        HStack(spacing: 12) {
                            Image(systemName: section.icon)
                                .foregroundStyle(.indigo)
                                .frame(width: 24)

                            Text(section.title)
                                .font(.body)

                            Spacer()

                            Toggle("", isOn: binding(for: section))
                                .labelsHidden()
                        }
                    }
                    .onMove(perform: moveSection)
                } header: {
                    Text("Bölüm Sıralaması & Gösterim")
                } footer: {
                    Text("Bölümleri sağdaki tutamaçlardan sürükleyerek ana sayfadaki sıralarını dilediğiniz gibi değiştirebilirsiniz.")
                }

                Section("Kütüphane İsmi") {
                    HStack {
                        Text("Başlık:")
                        TextField("Kitaplığım", text: $profileName)
                            .textFieldStyle(.roundedBorder)
                    }
                }

                Section {
                    Button(role: .destructive) {
                        resetToDefault()
                    } label: {
                        HStack {
                            Spacer()
                            Text("Varsayılan Düzeni Geri Yükle")
                            Spacer()
                        }
                    }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Ana Sayfayı Özelleştir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bitti") { dismiss() }
                }
            }
            .onAppear {
                loadSections()
            }
        }
    }

    private func loadSections() {
        if let data = sectionOrderJson.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([HomeDashboardSection].self, from: data),
           !decoded.isEmpty {
            self.sections = decoded
        } else {
            self.sections = HomeDashboardSection.allCases
        }
    }

    private func saveSections() {
        if let data = try? JSONEncoder().encode(sections),
           let json = String(data: data, encoding: .utf8) {
            sectionOrderJson = json
        }
    }

    private func moveSection(from source: IndexSet, to destination: Int) {
        sections.move(fromOffsets: source, toOffset: destination)
        saveSections()
        HapticManager.impact(.light)
    }

    private func resetToDefault() {
        withAnimation {
            sections = HomeDashboardSection.allCases
            showHomeReadingHero = true
            showHomeGoalCard = true
            showHomeCategoryLibrary = true
            showHomeQuoteCard = true
            saveSections()
        }
        HapticManager.notification(.warning)
    }

    private func binding(for section: HomeDashboardSection) -> Binding<Bool> {
        switch section {
        case .currentlyReading:
            return $showHomeReadingHero
        case .readingGoals:
            return $showHomeGoalCard
        case .categoryLibrary:
            return $showHomeCategoryLibrary
        case .featuredQuote:
            return $showHomeQuoteCard
        }
    }
}
