//
//  LibraryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import VisionKit

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.addedDate, order: .reverse) private var books: [Book]
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("readingGoal2026") private var readingGoal: Int = 20

    // Dashboard Customization Toggles
    @AppStorage("showHomeCategoryLibrary") private var showHomeCategoryLibrary: Bool = true

    @State private var viewModel = LibraryViewModel()
    @State private var statsVM = StatisticsViewModel()
    @State private var scannerVM = ScannerViewModel()

    // Sheet States
    @State private var showSearchSheet = false
    @State private var showScannerSheet = false
    @State private var showManualEntry = false
    @State private var showScannedList = false
    @State private var showCameraDeniedAlert = false
    @State private var showCustomizeSheet = false
    @State private var showDetailedAnalytics = false

    // Quick session sheet
    @State private var activeReadingBookForSession: Book? = nil

    // Navigation Destinations
    @State private var selectedBookForDetail: Book? = nil
    @State private var selectedBookForEdit: Book? = nil

    private var currentlyReadingBooks: [Book] {
        books.filter { $0.status == .reading }
    }

    private var allQuotes: [(quote: BookQuote, book: Book)] {
        books.flatMap { book in
            book.safeQuotes.map { (quote: $0, book: book) }
        }
    }

    private var filteredBooks: [Book] {
        viewModel.filteredBooks(books)
    }

    var body: some View {
        NavigationStack {
            Group {
                if books.isEmpty {
                    emptyLibraryView
                } else {
                    mainScrollView
                }
            }
            .background(AppColors.background)
            .searchable(text: $viewModel.searchText, prompt: "Başlık, yazar veya yayınevi ara...")
            .navigationTitle(profileName.isEmpty ? "Kitaplığım" : profileName)
            .navigationDestination(item: $selectedBookForDetail) { book in
                BookDetailView(book: book)
            }
            .navigationDestination(item: $selectedBookForEdit) { book in
                BookFormView(book: book)
            }
            .toolbar {
                toolbarLeadingContent
                toolbarTrailingContent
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

    // MARK: - Main ScrollView
    private var mainScrollView: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                if filteredBooks.isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                        .padding(.top, 40)
                } else {
                    // 1. Dashboard Area (Only visible when not searching)
                    if viewModel.searchText.isEmpty && viewModel.groupingMode == .all {
                        LibraryDashboardView(
                            readingBooks: currentlyReadingBooks,
                            allQuotes: allQuotes,
                            statsVM: statsVM,
                            readingGoal: readingGoal,
                            onStartSession: { activeReadingBookForSession = $0 },
                            onOpenAnalytics: { showDetailedAnalytics = true }
                        )
                    }

                    // 2. Grouping Filter Chips
                    if showHomeCategoryLibrary && !books.isEmpty {
                        categoryPickerSection
                    }

                    // 3. Primary Book Content (List / Grid / Bookshelf / Groups)
                    LibraryContentView(
                        books: books,
                        filteredBooks: filteredBooks,
                        searchText: viewModel.searchText,
                        displayMode: viewModel.displayMode,
                        groupingMode: viewModel.groupingMode,
                        onSelect: { selectedBookForDetail = $0 },
                        onEdit: { selectedBookForEdit = $0 },
                        onDelete: { book in modelContext.delete(book) },
                        onStartSession: { activeReadingBookForSession = $0 },
                        onIncrementProgress: { book, delta in
                            withAnimation {
                                book.incrementProgress(by: delta)
                                try? modelContext.save()
                            }
                            HapticManager.impact(.light)
                        }
                    )

                    // 4. Customize Dashboard Footer
                    if !books.isEmpty && viewModel.searchText.isEmpty {
                        customizeButtonFooter
                    }
                }

                Spacer(minLength: 24)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Category / Grouping Chips
    private var categoryPickerSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LibraryViewModel.GroupingMode.allCases) { mode in
                    let isSelected = viewModel.groupingMode == mode
                    Button {
                        withAnimation(AppAnimation.springSnappy) {
                            viewModel.groupingMode = mode
                        }
                        HapticManager.selection()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: modeIcon(for: mode))
                                .font(AppTypography.caption)
                            Text(mode.rawValue)
                                .font(AppTypography.subheadlineBold)
                            if mode == .all {
                                Text("\(books.count)")
                                    .font(AppTypography.captionSmall.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(isSelected ? Color.white.opacity(0.25) : AppColors.primaryLight)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 38)
                        .background(isSelected ? AppColors.primary : AppColors.card)
                        .foregroundStyle(isSelected ? .white : AppColors.textPrimary)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule().stroke(isSelected ? Color.clear : AppColors.separator.opacity(0.4), lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, AppSpacing.md)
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

    // MARK: - Empty Library View
    private var emptyLibraryView: some View {
        ContentUnavailableView {
            Label {
                Text("Kütüphaneniz Henüz Boş")
                    .font(AppTypography.title3)
            } icon: {
                Image(systemName: "books.vertical.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(AppColors.primary.opacity(0.8))
            }
        } description: {
            Text("Arama yaparak, barkod tarayarak veya elle kütüphanenize ilk kitabınızı ekleyebilirsiniz.")
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.textSecondary)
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
                        .font(AppTypography.headline)
                    Text("Kitap Ekle")
                        .font(AppTypography.headline)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(AppColors.primary)
                .foregroundStyle(.white)
                .clipShape(Capsule())
                .appShadow(AppShadow.card)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Toolbar Items
    @ToolbarContentBuilder
    private var toolbarLeadingContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Section("Okuma Durumu") {
                    Picker("Durum", selection: $viewModel.selectedStatus) {
                        Text("Tümü").tag(nil as ReadingStatus?)
                        ForEach(ReadingStatus.allCases) { status in
                            Text(status.localizedKey).tag(status as ReadingStatus?)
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
                    .foregroundStyle(isActive ? AnyShapeStyle(AppColors.primary) : AnyShapeStyle(AppColors.textPrimary))
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarTrailingContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            // View Mode Menu
            Menu {
                ForEach(LibraryViewModel.DisplayMode.allCases) { mode in
                    Button {
                        withAnimation(AppAnimation.springSnappy) {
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

    // MARK: - Customize Footer
    private var customizeButtonFooter: some View {
        Button {
            showCustomizeSheet = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "slider.horizontal.3")
                Text("Ana Sayfayı Özelleştir")
            }
            .font(AppTypography.subheadlineBold)
            .foregroundStyle(AppColors.textSecondary)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(AppColors.card)
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(AppColors.separator.opacity(0.4), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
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
