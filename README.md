# Kitaplarim

A modern, privacy-focused personal book library tracker for iOS, built with SwiftUI, SwiftData, and ActivityKit.

## Key Features

- **Book Cataloging**: Add books via **barcode scanning**, **title/author/ISBN search** (Open Library with Google Books fallback), or **manual entry**.
- **Reading Sessions & Live Activities**: Built-in reading timer with wall-clock background tracking, dynamic motivational feedback, and live Dynamic Island & Lock Screen Live Activities with interactive controls (Pause / Resume / Finish).
- **Home Screen Widgets**: Quick-look widget showing your most recently read book, current page progress, and interactive page update buttons.
- **Reading Analytics & Goals**: Set yearly reading goals, visualize reading pace over time (books & pages), and track reading habits.
- **Customizable Library Views**: Switch between **List**, 2-column **Grid**, and realistic 3D **Bookshelf** cover views. Drag-to-reorder dashboard sections.
- **Social & Story Sharing**: Export cinematic book posters, editorial quote cards, and Instagram story-ready graphics with custom themes.
- **Lists & Organization**: Custom reading lists with custom icons, color tags, and notes.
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
│   ├── OpenLibraryAPI.swift              # Primary book search & ISBN lookup
│   └── GoogleBooksAPI.swift              # Fallback book metadata provider
KitaplarimWidgetExtension/
├── CurrentlyReadingWidget.swift          # Home Screen interactive widget
├── ReadingSessionLiveActivity.swift      # Dynamic Island & Lock Screen ActivityKit view
└── ReadingSessionLiveActivityIntents.swift# Interactive AppIntents for widget controls
KitaplarimTests/                          # Unit & integration test suites
```

## APIs

| API | Usage | Key Required |
|-----|-------|-------------|
| [Open Library](https://openlibrary.org/developers/api) | Primary search + ISBN barcode lookup | No |
| [Google Books](https://developers.google.com/books) | Fallback when Open Library returns 0 results | Yes (free) |

**Fallback strategy:** Queries Open Library first. If no results are found, it queries Google Books automatically to maximize coverage for Turkish and indie releases.

## Requirements

- **iOS 17+** (Live Activities & AppIntents require iOS 16.1+)
- **Xcode 16+**
- App Groups entitlement (`group.com.omerkose.Kitaplarim`) for widget and Live Activity synchronization
- Zero external third-party package dependencies (pure Apple frameworks)

## Localization

Fully localized in **English** and **Turkish** via `Localizable.xcstrings`.

## Setup

1. (Optional) Get a free Google Books API key from [Google Cloud Console](https://console.cloud.google.com) and add it to `GoogleBooksAPI.swift`.
2. Open `Kitaplarim.xcodeproj` in Xcode and select your Development Team for signing & capabilities.
3. Build and run the `Kitaplarim` scheme on simulator or physical device.
