# Kitaplarim

A modern, privacy-focused personal book library tracker for iOS, built with SwiftUI, SwiftData, and ActivityKit.

## Key Features

- **Book Cataloging**: Add books via **barcode scanning**, **title/author/ISBN search** (powered by `KitaplarimBackend` PostgreSQL trigram search), or **manual entry**.
- **Reading Sessions & Live Activities**: Built-in reading timer with wall-clock background tracking, dynamic motivational feedback, and live Dynamic Island & Lock Screen Live Activities with interactive controls (Pause / Resume / Finish).
- **Home Screen Widgets**: Quick-look widgets showing your currently read book, daily quotes, yearly goal progress, and interactive page update buttons.
- **Reading Analytics & Goals**: Dedicated **Okuma** tab with yearly reading goals, reading heatmap, streak tracking, ex-libris badges, and pace charts.
- **Customizable Library Views**: Switch between **List** and **Grid** cover views with customizable dashboard sections.
- **Social & Story Sharing**: Export editorial book posters, quote cards, and story-ready graphics with custom themes.
- **Lists & Organization**: Dedicated **Listeler** tab with custom icons, color tags, and notes.
- **Your Own Files (Dosyalar)**: Open your own PDF and plain-text files (Files app, Share sheet / "Open in", or the in-app picker). Files stay only on the device (`Documents/Dosyalarım`, visible in the Files app), with per-file progress, "continue where you left off", and on-device text-to-speech (sentence/word highlighting, background playback, lock-screen controls). Nothing is uploaded.
- **Offline-First Sync & Backup**: Bi-directional delta sync (`/api/v1/sync`), automatic iCloud backup (`ReadingSession` & `Book` history), and CSV/JSON import/export.
- **Data Portability**: Export and import your library via localized CSV documents.

## Architecture

Built with **MVVM** and modern Swift features (SwiftData `@Model`, `@Observable`, ActivityKit, AppIntents, and App Groups).

```
Kitaplarim/
├── App/                        # App entry point (KitaplarimApp, ContentView)
├── Features/                   # One folder per feature: Views/, ViewModels/, Services/
│   ├── Library/                # Home, dashboard, library content, sheet router
│   ├── BookDetail/             # Detail sections, sheets, book form (+ BookFormViewModel)
│   ├── Search/                 # Search views and SearchViewModel
│   ├── Scanner/                # Barcode/OCR scanners, capture controller, ScannerViewModel
│   ├── Lists/                  # Lists, list detail, reorder mode, list membership
│   ├── Goals/                  # Reading goals, statistics, streak/daily goal calculators
│   ├── ReadingSession/         # Session sheet, timer, session engine
│   ├── Documents/              # Own PDF/TXT files: store, readers (PDFKit/TextKit), text-to-speech
│   └── Settings/               # Settings, backups, CSV import/export, diagnostics
├── Core/                       # App-wide infrastructure services
│   ├── Networking/             # Catalog REST client (BackendBookAPI), BookSearchService
│   ├── Sync/                   # Offline-first sync with the backend
│   ├── Widgets/                # Widget payload building, cover cache, widget sync
│   ├── LiveActivity/           # Reading session Live Activity
│   ├── Lifecycle/              # Scene lifecycle orchestration (AppLifecycleCoordinator)
│   ├── Notifications/          # Reminder scheduling (plan builder + scheduler)
│   ├── Persistence/            # Backups and CSV import/export engines
│   └── Diagnostics/            # MetricKit diagnostics
├── Shared/                     # Reusable cross-feature modules
│   ├── Models/                 # SwiftData @Model entities and shared DTOs
│   ├── Components/             # Cards/, Rows/, Modifiers/, Primitives/, Sheets/
│   ├── Theme/                  # App theme colors and typography
│   ├── Helpers/                # ISBN, date formatters, reading goal store, utilities
│   └── WidgetShared/           # Sources compiled into both the app and the widget
└── Resources/                  # Assets and localization strings
KitaplarimWidgetExtension/      # Widgets (currently reading, goal, daily quote), Live Activity UI
KitaplarimTests/                # Unit test suites
```

## APIs

| API | Usage | Key Required |
|-----|-------|-------------|
| Local Backend API | Primary catalog search, fuzzy matching & ISBN lookup | No |
| Local Backend Sync | Offline-first two-way cloud sync (/api/v1/sync) | No |
**Offline-First Architecture:** SwiftData is the primary local source of truth; `LibrarySyncService` synchronizes deltas and tombstone deletions with `KitaplarimBackend` when reachable.
## Requirements

- **iOS 17+** (Live Activities & AppIntents require iOS 16.1+)
- **Xcode 16+**
- App Groups entitlement (`group.com.omerkose.Kitaplarim`) for widget and Live Activity synchronization
- Zero external third-party package dependencies (pure Apple frameworks)

## Localization

Fully localized in **English** and **Turkish** via `Localizable.xcstrings`.

## Setup

1. Ensure the local .NET backend (`KitaplarimBackend`) is running.
2. Open `Kitaplarim.xcodeproj` in Xcode and select your Development Team for signing & capabilities.
3. Build and run the `Kitaplarim` scheme on simulator or physical device.
