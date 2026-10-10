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
    @AppStorage("profileAvatarBase64") private var profileAvatarBase64: String = ""
    @AppStorage("profileIconName") private var profileIconName: String = "books.vertical.fill"
    @AppStorage("readingGoal2026") private var readingGoal: Int = 20
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"

    private var preferredColorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }
    @State private var viewModel = LibraryViewModel()
    @State private var statsVM = StatisticsViewModel()
    @State private var scannerVM = ScannerViewModel()
    @State private var syncService = LibrarySyncService.shared
    @State private var toast: ToastMessage? = nil

    // Sheet States
    @State private var showSearchSheet = false
    @State private var showScannerSheet = false
    @State private var showManualEntry = false
    @State private var showScannedList = false
    @State private var showCameraDeniedAlert = false
    @State private var showCustomizeSheet = false
    @State private var showDetailedAnalytics = false
    @State private var showSettingsSheet = false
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
            ZStack {
                AppColors.background.ignoresSafeArea()
                Group {
                    if books.isEmpty {
                        emptyLibraryView
                    } else {
                        mainScrollView
                    }
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Başlık, yazar veya yayınevi ara...")
            .navigationTitle(profileName.isEmpty ? "Kitaplığım" : profileName)
            .navigationDestination(item: $selectedBookForDetail) { book in
                BookDetailView(book: book)
            }
            .navigationDestination(item: $selectedBookForEdit) { book in
                BookFormView(book: book)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showSettingsSheet = true
                    } label: {
                        if let data = Data(base64Encoded: profileAvatarBase64), let img = UIImage(data: data) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 26, height: 26)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(AppColors.border, lineWidth: 1))
                        } else {
                            Image(systemName: profileIconName.isEmpty ? "gearshape" : profileIconName)
                                .font(.system(size: 17))
                                .foregroundStyle(AppColors.primary)
                        }
                    }
                    .accessibilityLabel("Profil ve Ayarlar")
                }
                toolbarTrailingContent
            }
            .sheet(isPresented: $showSearchSheet) {
                NavigationStack { BookSearchView(isSheet: true) }
            }
            .sheet(isPresented: $showScannerSheet) { scannerSheet }
            .sheet(isPresented: $showScannedList) {
                ScannedBooksView(viewModel: scannerVM) {
                    Task { @MainActor in try? await Task.sleep(for: .milliseconds(300)); showScannerSheet = true }
                }
            }
            .sheet(isPresented: $showManualEntry) { BookFormView() }
            .sheet(isPresented: $showCustomizeSheet) { CustomizeDashboardSheetView() }
            .sheet(isPresented: $showDetailedAnalytics) { DetailedAnalyticsSheet() }
            .sheet(isPresented: $showSettingsSheet) {
                SettingsView()
            }
            .sheet(item: $activeReadingBookForSession) { book in
                ReadingSessionSheet(book: book)
            }
            .cameraPermissionAlert(isPresented: $showCameraDeniedAlert)
            .onAppear {
                statsVM.update(from: books)
            }
            .onChange(of: books.widgetFingerprint) { _, _ in
                statsVM.update(from: books)
            }
            .logViewAppearance("LibraryView")
            .toast($toast)
            .onChange(of: syncService.status) { _, newStatus in
                if case .error(let msg) = newStatus {
                    toast = ToastMessage(message: msg, type: .error)
                }
            }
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
                            onSelectBook: { selectedBookForDetail = $0 },
                            onStartSession: { book in
                                if book.status != .reading {
                                    book.status = .reading
                                }
                                book.lastReadDate = Date()
                                WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
                                WidgetDataSyncService.shared.syncImmediately(books: books)
                                activeReadingBookForSession = book
                            },
                            onOpenAnalytics: { showDetailedAnalytics = true }
                        )
                    }

                    // 2. Active Filter & Grouping Indicator (Subtle, dismissible)
                    if (viewModel.groupingMode != .all || viewModel.selectedStatus != nil) && !books.isEmpty {
                        activeFiltersSection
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
                        onDelete: { book in
                            LibrarySyncService.shared.recordDeletion(bookId: book.id)
                            modelContext.delete(book)
                        },
                        onStartSession: { book in
                            if book.status != .reading {
                                book.status = .reading
                            }
                            book.lastReadDate = Date()
                            WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
                            WidgetDataSyncService.shared.syncImmediately(books: books)
                            activeReadingBookForSession = book
                        },
                        onIncrementProgress: { book, delta in
                            withAnimation {
                                book.incrementProgress(by: delta)
                                try? modelContext.save()
                            }
                            WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
                            WidgetDataSyncService.shared.syncImmediately(books: books)
                            HapticManager.impact(.light)
                        }
                    )
                    // 4. Customize Home / Library Button at the bottom
                    if viewModel.searchText.isEmpty {
                        Button {
                            showCustomizeSheet = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "slider.horizontal.3")
                                    .font(AppTypography.caption)
                                Text("Ana Sayfayı Düzenle")
                                    .font(AppTypography.subheadlineBold)
                            }
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(AppColors.card)
                            .clipShape(Capsule())
                            .appSubtleBorder(radius: AppRadius.badge)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, AppSpacing.sm)
                    }
                }
                Spacer(minLength: 24)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Active Filter & Grouping Indicator
    private var activeFiltersSection: some View {
        HStack(spacing: 8) {
            if viewModel.groupingMode != .all {
                Button {
                    withAnimation(AppAnimation.springSnappy) {
                        viewModel.groupingMode = .all
                    }
                    HapticManager.selection()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: modeIcon(for: viewModel.groupingMode))
                            .font(AppTypography.captionSmall)
                        Text(viewModel.groupingMode.rawValue)
                            .font(AppTypography.captionBold)
                        Image(systemName: "xmark.circle.fill")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppColors.card)
                    .foregroundStyle(AppColors.textPrimary)
                    .clipShape(Capsule())
                    .appSubtleBorder(radius: AppRadius.badge)
                }
                .buttonStyle(.plain)
            }

            if let status = viewModel.selectedStatus {
                Button {
                    withAnimation(AppAnimation.springSnappy) {
                        viewModel.selectedStatus = nil
                    }
                    HapticManager.selection()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: status.icon)
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(status.color)
                        Text(status.localizedKey)
                            .font(AppTypography.captionBold)
                        Image(systemName: "xmark.circle.fill")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppColors.card)
                    .foregroundStyle(AppColors.textPrimary)
                    .clipShape(Capsule())
                    .appSubtleBorder(radius: AppRadius.badge)
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .padding(.horizontal, AppSpacing.md)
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
    private var toolbarTrailingContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            // Consolidated View, Group, Sort & Filter Menu
            Menu {
                Section("Görünüm") {
                    Picker("Görünüm", selection: $viewModel.displayMode) {
                        ForEach(LibraryViewModel.DisplayMode.allCases) { mode in
                            Label(mode.rawValue, systemImage: mode.icon)
                                .tag(mode)
                        }
                    }
                }

                Section("Grupla") {
                    Picker("Gruplama", selection: $viewModel.groupingMode) {
                        ForEach(LibraryViewModel.GroupingMode.allCases) { mode in
                            Label(mode.rawValue, systemImage: modeIcon(for: mode))
                                .tag(mode)
                        }
                    }
                }

                Section("Sırala") {
                    Picker("Sıralama", selection: $viewModel.sortOption) {
                        ForEach(LibraryViewModel.SortOption.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                }

                Section("Filtrele") {
                    Picker("Okuma Durumu", selection: $viewModel.selectedStatus) {
                        Text("Tüm Durumlar").tag(nil as ReadingStatus?)
                        ForEach(ReadingStatus.allCases) { status in
                            Label(status.localizedKey, systemImage: status.icon)
                                .tag(status as ReadingStatus?)
                        }
                    }
                }

                Section {
                    Button {
                        showCustomizeSheet = true
                    } label: {
                        Label("Ana Sayfayı Düzenle", systemImage: "slider.horizontal.3")
                    }
                }
            } label: {
                let isModified = viewModel.isFiltered || viewModel.groupingMode != .all
                Image(systemName: isModified ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    .foregroundStyle(AppColors.primary)
                    .opacity(isModified ? 1.0 : 0.7)
            }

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
                    .foregroundStyle(AppColors.primary)
            }
        }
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
                    Task { @MainActor in try? await Task.sleep(for: .milliseconds(300)); showScannedList = true }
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
