# Kitaplarım — Audit & Improvement Plan (iOS + Backend)

Scope: `Kitaplarim/` (SwiftUI + SwiftData, widgets, Live Activity) and `KitaplarimBackend/` (.NET 10, EF Core, PostgreSQL).
Complements `ROADMAP.md`. Updated: 18 October 2026.

## Out of scope for now (owner controls these locally)
Do **not** touch in any phase below:
- `BackendBookAPI.swift:27` fallback URL (`http://192.168.1.23:5050/...`)
- `SettingsView.swift:18,292` `backend_host` default/placeholder
- `Properties/launchSettings.json` ports, `appsettings*.json` connection strings / hosts
- HTTP → HTTPS switch, README port/URL text where locally pinned

---

## Completed Improvements
- [x] **SwiftData Container & Sync Integrity**: Restored `.modelContainer(sharedModelContainer)` in `KitaplarimApp.swift`; updated `Book.updatedAt` across all mutating paths (`setProgress`, status, rating, notes, quotes, lists, form edits) and fixed `LibrarySyncService` LWW comparison.
- [x] **Backend Composite Key, Trigram Author Index & Hardening**: Added migration `20261017120000_HardenSchemaAndCompositeKey` for `(device_id, id)` PK on `user_books`, `authors_text` GIN trigram index (`ix_books_authors_trgm`), `enrichment_attempts` cap (max 3), server-side timestamp clamping, payload validation, `/health` DB connectivity check, `RateLimiter` middleware, `Dockerfile`, and `docker-compose.yml`.
- [x] **Widget & Live Activity Overhaul**:
  - Rebuilt `CurrentlyReadingWidget`, `ReadingGoalWidget`, and `DailyQuoteWidget` (`Small`, `Medium`, `Large`) with warm layered paper gradients, custom capsule progress bars, spine-highlighted covers, and App Group cover caching from `ImageCache`.
  - Fixed `ReadingSessionLiveActivity` timer overflow using `timerReferenceDate`, moved Expanded Dynamic Island title/controls to `.bottom` below the camera housing, and connected two-way Darwin notifications + `LiveActivitySyncState` with `ReadingSessionSheet`.
- [x] **Main Page Scaling, Connectivity Banner & Navigation Polish**:
  - Capped Main Page (`Kitaplık`) recent list to the last 10 books with a **"Tüm Kitapları Gör"** button leading to `AllBooksLibraryView` for browsing hundreds of books.
  - Added a persistent connectivity/server status banner on `Kitaplık` that auto-checks `/health` every 10 seconds and clears automatically when back online.
  - Unified list rows with comfortable spacing (`12pt` vertical padding), capsule borders on pill components, subtle translucent navigation bar blur, vertical book-cover proportioned `ListGridCard`, and developer-only IP address visibility in `SettingsView`.
- [x] **Book Detail Page Redesign**:
  - Added ambient cover glow, tactile rating pill, adaptive horizontally scrollable metadata strip (`ViewThatFits` + `ScrollView(.horizontal)`), interactive page `Slider` + `Sayfa X / Y` input pill + steppers, card-styled `Kişisel Notlarım` & `Listelerim`, and ignored accidental `<10s` timer starts in `ReadingSessionSheet`.
---

## Phase 2 — Usability, Navigation Flows & Apple HIG

### 2.1 Deduplicate Navigation Entry Points
- **Search duplication**: `Ara` is now a dedicated tab, but `LibraryView.swift:324,411` still has two toolbar buttons that open `BookSearchView` in a modal sheet. Remove the redundant sheet triggers and change `LibraryView.swift:76` search prompt to `"Kitaplığımda ara..."`.
- **Reading Goals duplication**: `Okuma` is now a dedicated tab, but `SettingsView.swift:167` still links to `ReadingGoalsDashboardView`. Remove the duplicate link from Settings.
- **Backup & Transfer consolidation**: Merge `CloudSyncSettingsView` and `ImportExportView` in `SettingsView` into a single **Yedekleme & Aktarım** screen.

### 2.2 Editorial Visual Consistency ("Old Bookshop")
- **Typography**: Apply serif fonts (`.system(..., design: .serif)`) consistently to book titles in `LibraryBookRow.swift:38`, `LibraryBookCard.swift:45`, and `CurrentlyReadingHeroView.swift:93`.
- **Status Stamp Chips (`ReadingStatusBadge.swift:12-25`)**: Replace `Capsule()` pill chips with 2pt-radius outlined stamp badges in small caps, always pairing icon + text.
- **Lists Grid Density (`ListsView.swift:18-22`)**: Change 3-column grid to a 2-column card-catalog layout so 2×2 book cover mosaics remain legible on iPhone screens.
- **Sheet Background (`ReadingSessionSheet.swift:149`)**: Replace `Color(.systemGroupedBackground)` with `AppColors.background`.
- **Button Contrast**: Replace hardcoded `.foregroundStyle(.white)` on primary buttons (`CurrentlyReadingHeroView.swift:136`, `BookDetailView.swift:428`) with `AppColors.onPrimary`.

### 2.3 Accessibility & Localization Hygiene
- Expand 30×30 pt buttons in `BookSearchRow.swift:101,109` to `44×44 pt` hit targets and add `.accessibilityLabel`.
- Replace fixed font sizes (`Theme.swift:64-67`) and fixed button heights (`CurrentlyReadingHeroView.swift:125`) with Dynamic Type styles.
- Unify `Localizable.xcstrings` (`sourceLanguage: "tr"`) so English device locale does not render a half-Turkish, half-English UI.

---

## Phase 3 — iOS Codebase Cleanup & Performance

- **Move Grouping Out of `body`**: `LibraryContentView.swift:124,181-207` runs `computeGroupedData()` on every render (violating ROADMAP B.1). Cache grouped sections in `LibraryViewModel`.
- **Reuse `DateFormatter` & `CachedAsyncImage`**: Cache the formatter in `ReadingHeatmapView.swift:33,67`; replace raw `AsyncImage` in `ListRow.swift:88` and `ListGridCard.swift:85` with `CachedAsyncImage`.
- **Deduplicate Widget Files**: Keep single shared copies of `ReadingSessionActivityAttributes.swift`, `ReadingSessionLiveActivityIntents.swift`, and `WidgetModels.swift` with target membership in both app and widget targets.
- **Delete Dead Code & Force Unwraps**: Remove unused `Services/ServiceContainer.swift`; replace `pub!` and `cat!` force unwraps in `LibraryViewModel.swift:145,158`.
- **Split 450+ Line Views (ROADMAP A.2)**: Break down `BookSearchView.swift` (563 lines), `ReadingSessionSheet.swift` (512 lines), `ReadingGoalsDashboardView.swift` (498 lines), `SettingsView.swift` (485 lines), `BookDetailView.swift` (455 lines), and `LibraryView.swift` (451 lines).

---

## Phase 4 — Backend & Database Hardening (`KitaplarimBackend`)

### 4.1 Search & Indexing Performance
- **Author Trigram Index**: `Authors.Any(a => EF.Functions.ILike(a, ...))` (`BookCatalogService.cs:27`) performs a sequential scan because `authors` (`text[]`) has no trigram index. Add a stored generated column (`array_to_string(authors, ' ')`) with a GIN `gin_trgm_ops` index.
- **Single-Query Catalog Stats (`BookEndpoints.cs:41-52`)**: Combine the 3 separate `CountAsync`/`AverageAsync` table scans into a single aggregate query.
- **Batch ISBN Upsert Lookup (`BookCatalogService.cs:120-130`)**: Batch pre-fetch matching ISBNs before the loop instead of up to 3 `FirstOrDefaultAsync` queries per book.

### 4.2 Background Enrichment & Sync Hardening
- **Stop Infinite Enrichment Loops (`BackgroundEnrichmentService.cs:60-70`)**: Add `EnrichmentAttempts` and `LastEnrichedAt` to `BookEntity`; stop querying Open Library after 3 failed attempts.
- **Clock-Skew Protection (`SyncEndpoints.cs:42-49`)**: Clamp incoming client `UpdatedAt` timestamps to `DateTimeOffset.UtcNow` so a fast device clock cannot lock out future edits.
- **Payload Validation (`SyncEndpoints.cs`)**: Validate `Rating` (`1..5`), `CurrentPage >= 0`, `PageCount >= CurrentPage`, and non-empty `Title` on non-deleted records.
- **Tombstone Hygiene**: Ignore tombstones for books that never existed on the server (`SyncEndpoints.cs:51-61`), and add pagination (`limit`/`cursor`) to `GET /api/v1/sync`.

### 4.3 Operations, Security & Tests
- **Database Health Check (`Program.cs:39`)**: Add `.AddDbContextCheck<AppDbContext>()` to `/health`.
- **Consistent RFC 7807 Errors**: Return `TypedResults.Problem(...)` / `Results.ValidationProblem(...)` across endpoints, and update iOS `BackendBookAPI` to surface server error messages.
- **CORS & Rate Limiting**: Restrict `AllowAll` CORS policy to `IsDevelopment()`; add ASP.NET Core `RateLimiter` middleware on `/api/v1/books/search` and `/api/v1/sync`.
- **Deployment & Tests**: Add `Dockerfile` + `docker-compose.yml` (per ROADMAP Section 4) and `WebApplicationFactory` integration tests in `KitaplarimBackend.Tests`.
