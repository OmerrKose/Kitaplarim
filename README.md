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
- **Offline-First Sync & Backup**: Bi-directional delta sync (`/api/v1/sync`), automatic iCloud backup (`ReadingSession` & `Book` history), and CSV/JSON import/export.
- **Data Portability**: Export and import your library via localized CSV documents.

## Architecture

Built with **MVVM** and modern Swift features (SwiftData `@Model`, `@Observable`, ActivityKit, AppIntents, and App Groups).

```
Kitaplarim/
├── Models/                     # SwiftData @Model entities (Book, ReadingSession, LibraryList)
├── ViewModels/                 # Observable state handlers (ScannerViewModel, etc.)
├── Views/
│   ├── Library/                # Library view, ReadingSessionSheet, dashboard components
│   ├── BookDetail/             # Modular book detail sections & status controls
│   ├── Search/                 # Search, manual book entry, and barcode scanner
│   ├── Lists/                  # Custom collections and list management
│   ├── Analytics/              # Charts, goal progress, and statistics
│   ├── Share/                  # Story and poster card sharing sheets
│   └── Components/             # Reusable UI components & custom styling
├── Services/
│   ├── ReadingLiveActivityService.swift  # Live Activity lifecycle & state management
│   ├── WidgetDataSyncService.swift       # Shared App Group payload & widget reload engine
│   ├── BackendBookAPI.swift              # Dedicated catalog & sync REST client
│   └── LibrarySyncService.swift          # Offline-first bi-directional sync engine
KitaplarimWidgetExtension/
├── CurrentlyReadingWidget.swift          # Home Screen interactive widget
├── ReadingSessionLiveActivity.swift      # Dynamic Island & Lock Screen ActivityKit view
└── ReadingSessionLiveActivityIntents.swift# Interactive AppIntents for widget controls
KitaplarimTests/                          # Unit & integration test suites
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
