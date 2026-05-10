# Kitaplarim

A personal book library tracker for iOS, built with SwiftUI and SwiftData.

## What It Does

- Add books by **barcode scan**, **title/author/ISBN search**, or **manual entry**
- Track reading status: Want to Read · Reading · Read
- Record reading progress (current page) with automatic completion detection
- Organize books into **custom lists** with icons and cover photos
- View reading statistics with per-status drill-down

## Architecture

**MVVM** with SwiftData persistence. One component per file.

```
Kitaplarim/
├── Models/
│   ├── Book.swift              # @Model, ReadingStatus enum
│   ├── BookItem.swift          # API result DTO
│   ├── LibraryList.swift       # @Model
│   └── RecentSearch.swift
├── ViewModels/
│   ├── ScannerViewModel.swift  # @Observable, barcode scan logic
│   └── SearchViewModel.swift   # ObservableObject (unused — search is in-view)
├── Views/
│   ├── Library/
│   │   ├── LibraryView.swift
│   │   └── EditBookView.swift
│   ├── Search/
│   │   ├── BookSearchView.swift
│   │   └── AddBookManualView.swift
│   ├── Scanner/
│   │   ├── ScannerView.swift       # UIViewControllerRepresentable
│   │   ├── ScannerSheetView.swift  # Camera UI + genie animation
│   │   └── ScannedBooksView.swift
│   ├── Lists/
│   │   ├── ListsView.swift
│   │   ├── ListDetailView.swift
│   │   ├── EditListView.swift
│   │   └── BookSelectionView.swift
│   ├── Settings/
│   │   ├── SettingsView.swift
│   │   └── StatDetailView.swift
│   ├── Components/
│   │   ├── LibraryBookRow.swift
│   │   ├── BookSearchRow.swift
│   │   ├── BookPreviewDetail.swift
│   │   ├── StarRatingView.swift
│   │   ├── DetailItem.swift
│   │   ├── ListRow.swift
│   │   └── CachedAsyncImage.swift
│   └── BookDetailView.swift
├── Services/
│   ├── OpenLibraryAPI.swift    # Primary search + ISBN lookup
│   ├── OpenLibraryModels.swift # Codable response models
│   ├── GoogleBooksAPI.swift    # Fallback for Turkish/missing books
│   └── ImageCache.swift
└── Resources/
    ├── Localizable.xcstrings   # EN + TR
    └── Assets.xcassets
```

## APIs

| API | Usage | Key Required |
|-----|-------|-------------|
| [Open Library](https://openlibrary.org/developers/api) | Primary search + ISBN barcode lookup | No |
| [Google Books](https://developers.google.com/books) | Fallback when Open Library returns 0 results | Yes (free) |

**Fallback strategy:** Open Library is queried first. If it returns 0 results, Google Books is automatically tried — improving coverage for Turkish and less common books.

**Cover images:**
- Open Library: `https://covers.openlibrary.org/b/id/<id>-M.jpg`
- Google Books: `https://books.google.com/books/content?id=...`

## Requirements

- **iOS 26+**
- **Xcode 16+**
- No third-party Swift packages

## Localization

Supports **English** and **Turkish** via `Localizable.xcstrings`.

## Setup

1. Get a free Google Books API key from [console.cloud.google.com](https://console.cloud.google.com)
2. Add it to `GoogleBooksAPI.swift` → `apiKey`
