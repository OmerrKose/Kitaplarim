//
//  LibraryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

enum LibrarySheet: Identifiable {
    case search
    case scanner
    case scannedList
    case manualEntry
    case customize
    case settings
    case readingSession(Book)

    var id: String {
        switch self {
        case .search:
            return "search"
        case .scanner:
            return "scanner"
        case .scannedList:
            return "scannedList"
        case .manualEntry:
            return "manualEntry"
        case .customize:
            return "customize"
        case .settings:
            return "settings"
        case .readingSession(let book):
            return "readingSession_\(book.id)"
        }
    }
}

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.addedDate, order: .reverse) private var books: [Book]
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("profileAvatarBase64") private var profileAvatarBase64: String = ""
    @AppStorage("profileIconName") private var profileIconName: String = "books.vertical.fill"
    @AppStorage("readingGoal2026") private var readingGoal: Int = 20
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @AppStorage("selectedTab") private var selectedTab: AppTab = .library
    @AppStorage("showHomeReadingHero") private var showHomeReadingHero: Bool = true

    private var preferredColorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }
    @State var viewModel = LibraryViewModel()
    @State private var statsVM = StatisticsViewModel()
    @State private var scannerVM = ScannerViewModel()
    @State private var syncService = LibrarySyncService.shared
    @State private var toast: ToastMessage? = nil

    // Sheet State
    @State var activeSheet: LibrarySheet? = nil
    @State private var showCameraDeniedAlert = false
    // Navigation Destinations
    @State private var selectedBookForDetail: Book? = nil
    @State private var selectedBookForEdit: Book? = nil
    @State private var showAllBooksCatalog: Bool = false

    private let homeRecentBooksLimit = 10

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

    private var isDefaultHomeMode: Bool {
        viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !viewModel.isFiltered
            && viewModel.groupingMode == .all
    }

    private var isCurrentlyReadingSectionVisible: Bool {
        showHomeReadingHero && !currentlyReadingBooks.isEmpty
    }

    private var homeRecentCandidateBooks: [Book] {
        isCurrentlyReadingSectionVisible
            ? filteredBooks.filter { $0.status != .reading }
            : filteredBooks
    }

    private var homeDisplayedBooks: [Book] {
        if isDefaultHomeMode {
            return Array(homeRecentCandidateBooks.prefix(homeRecentBooksLimit))
        }
        return filteredBooks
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
            .background(AppColors.background.ignoresSafeArea())
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: "Kitaplığımda ara..."
            )
            .navigationTitle(profileName.isEmpty ? "Kitaplığım" : profileName)
            .navigationBarTitleDisplayMode(.inline)
            .transparentNavigationBar()
            .navigationDestination(item: $selectedBookForDetail) { book in
                BookDetailView(book: book)
            }
            .navigationDestination(item: $selectedBookForEdit) { book in
                BookFormView(book: book)
            }
            .navigationDestination(isPresented: $showAllBooksCatalog) {
                AllBooksLibraryView(
                    books: books,
                    onSelect: { selectedBookForDetail = $0 },
                    onEdit: { selectedBookForEdit = $0 },
                    onDelete: { book in
                        LibrarySyncService.shared.recordDeletion(bookId: book.id)
                        modelContext.delete(book)
                    },
                    onStartSession: { book in
                        startReadingSession(for: book)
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
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        activeSheet = .settings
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
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .search:
                    NavigationStack { BookSearchView(isSheet: true) }
                case .scanner:
                    scannerSheet
                case .scannedList:
                    ScannedBooksView(viewModel: scannerVM) {
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(300))
                            activeSheet = .scanner
                        }
                    }
                case .manualEntry:
                    BookFormView()
                case .customize:
                    CustomizeDashboardSheetView()
                case .settings:
                    SettingsView()
                case .readingSession(let book):
                    ReadingSessionSheet(book: book)
                }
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
        }
    }

    // MARK: - Main ScrollView
    private var mainScrollView: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                // 0. Persistent Connectivity / Server Status Banner (stays until online; backoff retry)
                if let issue = syncService.connectionIssue {
                    ConnectionStatusBanner(issue: issue) {
                        BlockingLoadingCenter.shared.begin()
                        defer { BlockingLoadingCenter.shared.end() }
                        if await syncService.manualRetry() == nil {
                            await syncService.sync(books: books, context: modelContext)
                        }
                    }
                }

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
                                startReadingSession(for: book)
                            },
                            onOpenAnalytics: { selectedTab = .reading }
                        )
                    }

                    // 2. Active Filter & Grouping Indicator (Subtle, dismissible)
                    if (viewModel.groupingMode != .all || viewModel.selectedStatus != nil) && !books.isEmpty {
                        activeFiltersSection
                    }

                    // 3. Section Header for Recent Books on Main Page
                    if isDefaultHomeMode && !homeRecentCandidateBooks.isEmpty {
                        HStack(alignment: .firstTextBaseline) {
                            Text(homeRecentCandidateBooks.count > homeRecentBooksLimit ? "Son Eklenenler" : "Kitaplarım")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(AppColors.textPrimary)

                            Spacer()

                            if homeRecentCandidateBooks.count > homeRecentBooksLimit {
                                Button {
                                    showAllBooksCatalog = true
                                } label: {
                                    HStack(spacing: 4) {
                                        Text("Tümünü Gör (\(filteredBooks.count))")
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 11, weight: .bold))
                                    }
                                    .font(AppTypography.captionBold)
                                    .foregroundStyle(AppColors.primary)
                                }
                                .buttonStyle(.plain)
                            } else {
                                Text("\(homeRecentCandidateBooks.count) kitap")
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                        .padding(.horizontal, AppSpacing.md)
                        .padding(.top, 4)
                    }

                    // 4. Primary Book Content (Recent 10 on Home, or full filtered list when searching/filtering)
                    LibraryContentView(
                        books: books,
                        filteredBooks: homeDisplayedBooks,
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
                            startReadingSession(for: book)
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

                    // 5. Prominent "Tüm Kitapları Gör" Button when user has > 10 books
                    if isDefaultHomeMode && filteredBooks.count > homeRecentBooksLimit {
                        Button {
                            showAllBooksCatalog = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "books.vertical.fill")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Tüm Kitapları Gör (\(filteredBooks.count) Kitap)")
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                Spacer()
                                Image(systemName: "arrow.right.circle.fill")
                                    .font(.system(size: 18))
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 14)
                            .background(AppColors.primary.opacity(0.12))
                            .foregroundStyle(AppColors.primary)
                            .clipShape(Capsule())
                            .appCapsuleBorder(color: AppColors.primary.opacity(0.35))
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, AppSpacing.md)
                        .padding(.top, 4)
                    }

                    // 6. Customize Home / Library Button at the bottom
                    if viewModel.searchText.isEmpty {
                        Button {
                            activeSheet = .customize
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
                            .appCapsuleBorder()
                        }
                        .buttonStyle(.plain)
                        .padding(.top, AppSpacing.sm)
                    }
                }
                Spacer(minLength: 24)
            }
            .padding(.vertical, 8)
        }
        .transparentNavigationBar()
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
                    .appCapsuleBorder()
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
                    .appCapsuleBorder()
                }
                .buttonStyle(.plain)
            }
            if viewModel.showOnlyLoaned {
                Button {
                    withAnimation(AppAnimation.springSnappy) {
                        viewModel.showOnlyLoaned = false
                    }
                    HapticManager.selection()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.primary)
                        Text("Ödünçte")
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
                    .appCapsuleBorder()
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .padding(.horizontal, AppSpacing.md)
    }

    func modeIcon(for mode: LibraryViewModel.GroupingMode) -> String {
        switch mode {
        case .all: return "books.vertical.fill"
        case .byAuthor: return "person.2.fill"
        case .byPublisher: return "building.2.fill"
        case .byCategory: return "folder.fill"
        case .bySeries: return "rectangle.stack.fill"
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
                Button { activeSheet = .search } label: {
                    Label("Kitap Ara", systemImage: "magnifyingglass")
                }
                Button { requestCameraAndOpenScanner() } label: {
                    Label("Barkod Tara", systemImage: "barcode.viewfinder")
                }
                Button { activeSheet = .manualEntry } label: {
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
                .foregroundStyle(AppColors.onPrimary)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.button))
                .appShadow(AppShadow.card)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Scanner Sheet
    @ViewBuilder
    private var scannerSheet: some View {
        BarcodeScannerSheet(
            viewModel: scannerVM,
            isScanning: Binding(
                get: {
                    if case .scanner = activeSheet { return true }
                    return false
                },
                set: { isScanning in
                    if !isScanning, case .scanner = activeSheet {
                        activeSheet = nil
                    }
                }
            ),
            onShowScannedList: {
                activeSheet = nil
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(300))
                    activeSheet = .scannedList
                }
            },
            onDismiss: { activeSheet = nil }
        )
    }

    func startReadingSession(for book: Book) {
        if book.status != .reading {
            book.status = .reading
        }
        book.lastReadDate = Date()
        WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
        WidgetDataSyncService.shared.syncImmediately(books: books)
        activeSheet = .readingSession(book)
    }

    func requestCameraAndOpenScanner() {
        CameraPermissionHelper.requestCameraAccess(
            onAuthorized: { activeSheet = .scanner },
            onDenied: { showCameraDeniedAlert = true }
        )
    }
}

