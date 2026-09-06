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
import Charts

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.addedDate, order: .reverse) private var books: [Book]
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("readingGoal2026") private var readingGoal: Int = 20
    @AppStorage("homeMiniChartMetric") private var homeMiniChartMetric: String = "pages"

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
            Group {
                if books.isEmpty {
                    emptyLibraryView
                } else {
                    mainLibraryScrollView
                }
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
                        Section("Okuma Durumu") {
                            Picker("Durum", selection: $viewModel.selectedStatus) {
                                Text("Tümü").tag(nil as ReadingStatus?)
                                ForEach(ReadingStatus.allCases) { status in
                                    Text(LocalizedStringKey(status.rawValue)).tag(status as ReadingStatus?)
                                }
                            }
                        }

                        Section("Sıralama") {
                            Picker("Sırala", selection: $viewModel.sortOption) {
                                ForEach(LibraryViewModel.SortOption.allCases) { option in
                                    Text(option.title).tag(option)
                                }
                            }
                        }
                    } label: {
                        let isActive = viewModel.isFiltered
                        Label("Filtrele & Sırala", systemImage: isActive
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
                    .disabled(viewModel.groupingMode != .all || books.isEmpty)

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

    // MARK: - Empty Library View (Full-Screen Spacious Layout)
    private var emptyLibraryView: some View {
        ContentUnavailableView {
            Label {
                Text("Kütüphaneniz Henüz Boş")
                    .font(.title3.bold())
            } icon: {
                Image(systemName: "books.vertical.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.indigo.opacity(0.8))
            }
        } description: {
            Text("Arama yaparak, barkod tarayarak veya manuel olarak kütüphanenize ilk kitabınızı ekleyebilirsiniz.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        } actions: {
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
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.headline.bold())
                    Text("Kitap Ekle")
                        .font(.headline.bold())
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Color.indigo)
                .foregroundStyle(.white)
                .clipShape(Capsule())
                .shadow(color: .indigo.opacity(0.35), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Main Library Content ScrollView
    private var mainLibraryScrollView: some View {
        ScrollView {
            VStack(spacing: 16) {
                if viewModel.filteredBooks(books).isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                        .padding(.top, 40)
                } else {
                    // Render sections dynamically according to customized order
                    ForEach(dashboardSections) { section in
                        switch section {
                        case .currentlyReading:
                            if showHomeReadingHero && !currentlyReadingBooks.isEmpty && viewModel.searchText.isEmpty && viewModel.groupingMode == .all {
                                CurrentlyReadingHeroView(
                                    readingBooks: currentlyReadingBooks,
                                    onStartSession: { activeReadingBookForSession = $0 }
                                )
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
                }

                Spacer(minLength: 20)
            }
            .padding(.vertical, 10)
        }
    }
    // MARK: - 2. Okuma Hedefi & Sayfa Mini Kartı
    private var readingGoalMiniCard: some View {
        Button {
            showDetailedAnalytics = true
        } label: {
            VStack(spacing: 12) {
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .stroke(Color.indigo.opacity(0.15), lineWidth: 6)
                            .frame(width: 52, height: 52)
                        let currentYearRead = statsVM.currentYearFinishedBooks
                        let goalRatio = readingGoal > 0 ? min(1.0, Double(currentYearRead) / Double(readingGoal)) : 0.0
                        Circle()
                            .trim(from: 0, to: goalRatio)
                            .stroke(
                                LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing),
                                style: StrokeStyle(lineWidth: 6, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 52, height: 52)

                        Text("%\(Int(goalRatio * 100))")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.indigo)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("\(Calendar.current.component(.year, from: Date())) Okuma Hedefi")
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                            Spacer()
                            HStack(spacing: 4) {
                                Text("Grafikler")
                                Image(systemName: "chevron.right")
                            }
                            .font(.caption.bold())
                            .foregroundStyle(.indigo)
                        }

                        Text("\(statsVM.currentYearFinishedBooks) / \(readingGoal) Kitap • \(statsVM.currentYearPagesRead) Sayfa")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                // Mini Monthly Activity Sparkline Chart
                if !statsVM.monthlyCounts.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Divider().opacity(0.6)
                        HStack {
                            Label(
                                homeMiniChartMetric == "pages" ? "Aylık Okunan Sayfa" : "Aylık Okunan Kitap",
                                systemImage: homeMiniChartMetric == "pages" ? "book.pages.fill" : "books.vertical.fill"
                            )
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)

                            Spacer()

                            // Toggle Pill: Kitap | Sayfa
                            HStack(spacing: 2) {
                                Button {
                                    withAnimation(.spring(response: 0.25)) {
                                        homeMiniChartMetric = "books"
                                    }
                                    HapticManager.selection()
                                } label: {
                                    Text("Kitap")
                                        .font(.system(size: 9, weight: .bold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .background(homeMiniChartMetric == "books" ? Color.indigo : Color.clear)
                                        .foregroundStyle(homeMiniChartMetric == "books" ? .white : .secondary)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    withAnimation(.spring(response: 0.25)) {
                                        homeMiniChartMetric = "pages"
                                    }
                                    HapticManager.selection()
                                } label: {
                                    Text("Sayfa")
                                        .font(.system(size: 9, weight: .bold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .background(homeMiniChartMetric == "pages" ? Color.purple : Color.clear)
                                        .foregroundStyle(homeMiniChartMetric == "pages" ? .white : .secondary)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(2)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(Capsule())
                        }

                        if homeMiniChartMetric == "pages" {
                            Chart(statsVM.monthlyPageCounts) { item in
                                BarMark(
                                    x: .value("Ay", item.monthName),
                                    y: .value("Sayfa", item.pages)
                                )
                                .foregroundStyle(
                                    item.pages > 0
                                        ? LinearGradient(colors: [.purple, .indigo], startPoint: .bottom, endPoint: .top)
                                        : LinearGradient(colors: [Color.gray.opacity(0.25), Color.gray.opacity(0.15)], startPoint: .bottom, endPoint: .top)
                                )
                                .cornerRadius(3)
                            }
                            .frame(height: 52)
                            .chartYAxis(.hidden)
                            .chartXAxis {
                                AxisMarks { _ in
                                    AxisValueLabel()
                                        .font(.system(size: 8))
                                }
                            }
                        } else {
                            Chart(statsVM.monthlyCounts) { item in
                                BarMark(
                                    x: .value("Ay", item.monthName),
                                    y: .value("Kitap", item.count)
                                )
                                .foregroundStyle(
                                    item.count > 0
                                        ? LinearGradient(colors: [.indigo, .purple], startPoint: .bottom, endPoint: .top)
                                        : LinearGradient(colors: [Color.gray.opacity(0.25), Color.gray.opacity(0.15)], startPoint: .bottom, endPoint: .top)
                                )
                                .cornerRadius(3)
                            }
                            .frame(height: 52)
                            .chartYAxis(.hidden)
                            .chartXAxis {
                                AxisMarks { _ in
                                    AxisValueLabel()
                                        .font(.system(size: 8))
                                }
                            }
                        }
                    }
                    .padding(.top, 2)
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
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                switch viewModel.displayMode {
                case .list:
                    scrollListView
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                case .grid:
                    scrollGridView
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                case .covers:
                    scrollCoversView
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: viewModel.displayMode)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: viewModel.groupingMode)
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
                    if book.status == .reading {
                        Button {
                            activeReadingBookForSession = book
                        } label: {
                            Label("Okuma Seansı Başlat", systemImage: "timer")
                        }
                        Button {
                            withAnimation {
                                book.incrementProgress(by: 10)
                                try? modelContext.save()
                            }
                            HapticManager.impact(.light)
                        } label: {
                            Label("+10 Sayfa İlerle", systemImage: "plus.circle")
                        }
                        Divider()
                    }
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

    // MARK: - 4.2 Kart Izgarası (2-Sütunlu Zengin Medya Kartları)
    private let gridColumns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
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
                    if book.status == .reading {
                        Button {
                            activeReadingBookForSession = book
                        } label: {
                            Label("Okuma Seansı Başlat", systemImage: "timer")
                        }
                        Button {
                            withAnimation {
                                book.incrementProgress(by: 10)
                                try? modelContext.save()
                            }
                            HapticManager.impact(.light)
                        } label: {
                            Label("+10 Sayfa İlerle", systemImage: "plus.circle")
                        }
                        Divider()
                    }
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

    // MARK: - 4.3 Kitaplık Rafı (Gerçekçi 3D Ahşap/Cam Raflar Üzerinde Kapaklar)
    private var scrollCoversView: some View {
        let filtered = viewModel.filteredBooks(books)
        let rows = stride(from: 0, to: filtered.count, by: 3).map {
            Array(filtered[$0..<Swift.min($0 + 3, filtered.count)])
        }

        return VStack(spacing: 8) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, chunk in
                BookshelfRowView(
                    books: chunk,
                    onSelect: { book in contextBookToDetail = book },
                    onDetail: { book in contextBookToDetail = book },
                    onEdit: { book in contextBookToEdit = book },
                    onDelete: { book in modelContext.delete(book) }
                )
            }
        }
        .padding(.top, 4)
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
