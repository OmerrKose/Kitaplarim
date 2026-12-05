//
//  LibraryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData


struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.addedDate, order: .reverse) private var books: [Book]
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("profileAvatarBase64") private var profileAvatarBase64: String = ""
    @AppStorage("profileIconName") private var profileIconName: String = "books.vertical.fill"
    @AppStorage(ReadingGoalStore.key(for: ReadingGoalStore.currentYear)) private var readingGoal: Int = ReadingGoalStore.defaultGoal
    @AppStorage("selectedTab") var selectedTab: AppTab = .library
    @AppStorage("showHomeReadingHero") private var showHomeReadingHero: Bool = true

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

    private var isDefaultHomeMode: Bool {
        viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !viewModel.isFiltered
            && viewModel.groupingMode == .all
    }

    var body: some View {
        NavigationStack {
            Group {
                if books.isEmpty {
                    EmptyLibraryView(
                        onSearch: { activeSheet = .search },
                        onScan: { requestCameraAndOpenScanner() },
                        onManualEntry: { activeSheet = .manualEntry }
                    )
                } else {
                    mainScrollView
                }
            }
            .paperBackground()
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
                        BookDeletionHelper.delete(book: book, context: modelContext)
                    },
                    onStartSession: { startReadingSession(for: $0) },
                    onIncrementProgress: { quickIncrement($0, by: $1) }
                )
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        activeSheet = .settings
                    } label: {
                        if let img = ProfileAvatar.image(from: profileAvatarBase64) {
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
            .librarySheets(activeSheet: $activeSheet, scannerVM: scannerVM)
            #if DEBUG
            .task {
                guard let readingBook = books.first(where: { $0.status == .reading }) ?? books.first else { return }
                switch DebugRoute.current {
                case "settings": activeSheet = .settings
                case "customize": activeSheet = .customize
                case "manualEntry": activeSheet = .manualEntry
                case "session": activeSheet = .readingSession(readingBook)
                case "celebration": activeSheet = .celebration(readingBook)
                case "share": activeSheet = .share(readingBook)
                case "book": selectedBookForDetail = readingBook
                case "bookOther": selectedBookForDetail = books.first(where: { $0.status == .read && !$0.safeQuotes.isEmpty })
                case "edit": selectedBookForEdit = readingBook
                case "allBooks": showAllBooksCatalog = true
                default: break
                }
            }
            #endif
            .cameraPermissionAlert(isPresented: $showCameraDeniedAlert)
            .onChange(of: books.widgetFingerprint, initial: true) { _, _ in
                statsVM.updateYearSummary(from: books)
            }
            .logViewAppearance("LibraryView")
            .toast($toast)
        }
    }

    // MARK: - Main ScrollView
    private var mainScrollView: some View {
        let readingBooks = books.filter { $0.status == .reading }
        let recentCandidates = showHomeReadingHero && !readingBooks.isEmpty
            ? books.filter { $0.status != .reading }
            : books
        let displayedBooks = Array(recentCandidates.prefix(homeRecentBooksLimit))

        return ScrollView {
            VStack(spacing: AppSpacing.md) {
                // 0. Connectivity / server status strip (auto-polls; disappears once online)
                if let issue = syncService.connectionIssue {
                    ConnectionStatusBanner(issue: issue)
                        .transition(.opacity)
                } else if syncService.hasPersistentSyncFailure {
                    SyncFailureStatusBanner {
                        activeSheet = .settings
                    }
                    .transition(.opacity)
                }

                // 1. Dashboard Area (Currently Reading Hero, optional Goal/Quote cards)
                LibraryDashboardView(
                    readingBooks: readingBooks,
                    books: books,
                    statsVM: statsVM,
                    readingGoal: readingGoal,
                    onSelectBook: { selectedBookForDetail = $0 },
                    onStartSession: { startReadingSession(for: $0) },
                    onOpenAnalytics: { selectedTab = .reading }
                )

                // 2. Section Header for Recent Books on Main Page
                if !recentCandidates.isEmpty {
                    SectionHeader(
                        title: "Kitaplarım",
                        count: books.count,
                        actionTitle: "Tümü",
                        action: { showAllBooksCatalog = true }
                    )
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.top, 4)

                    // 3. Recent Books List
                    LibraryContentView(
                        filteredBooks: displayedBooks,
                        searchText: "",
                        displayMode: .list,
                        groupingMode: .all,
                        onSelect: { selectedBookForDetail = $0 },
                        onEdit: { selectedBookForEdit = $0 },
                        onDelete: { book in
                            BookDeletionHelper.delete(book: book, context: modelContext)
                        },
                        onStartSession: { startReadingSession(for: $0) },
                        onIncrementProgress: { quickIncrement($0, by: $1) }
                    )
                }

                // 4. Prominent "Tüm Kitapları Gör" Button when user has > 10 books
                if books.count > homeRecentBooksLimit {
                    Button {
                        showAllBooksCatalog = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "books.vertical.fill")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Tüm Kitapları Gör (\(books.count) Kitap)")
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

                Spacer(minLength: 24)
            }
            .padding(.vertical, 8)
            .animation(.easeInOut(duration: 0.25), value: syncService.connectionIssue)
        }
        .transparentNavigationBar()
    }

    func startReadingSession(for book: Book) {
        BookProgressSyncHelper.beginReading(book)
        activeSheet = .readingSession(book)
    }

    func requestCameraAndOpenScanner() {
        CameraPermissionHelper.requestCameraAccess(
            onAuthorized: { activeSheet = .scanner },
            onDenied: { showCameraDeniedAlert = true }
        )
    }

    private func quickIncrement(_ book: Book, by delta: Int) {
        BookProgressSyncHelper.quickIncrement(book, by: delta, context: modelContext)
        HapticManager.impact(.light)
    }
}
