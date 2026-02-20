# Kitaplarim

A personal book library tracker for iOS, built with SwiftUI and SwiftData.

## What It Does

- Add books by **barcode scan**, **title/author/ISBN search**, or **manual entry**
- Track reading status: Want to Read · Reading · Read
- Record reading progress (current page) with auto-completion
- Organize books into **custom lists**
- View reading statistics

## Architecture

**MVVM** with SwiftData persistence.

```
Kitaplarim/
├── Models/             # Book, ReadingStatus, BookItem, RecentSearch
├── ViewModels/         # ScannerViewModel, SearchViewModel
├── Views/
│   ├── Library/        # LibraryView, LibraryBookRow
│   ├── Search/         # BookSearchView, BookSearchRow, BookPreviewDetail
│   ├── Scanner/        # ScannerSheetView, ScannedBooksView
│   ├── Lists/          # ListsView, ListDetailView, EditListView
│   ├── Settings/       # SettingsView, StatDetailView
│   ├── Components/     # AddBookManualView, EditBookView, ...
│   └── BookDetailView
├── Services/           # OpenLibraryAPI
└── Resources/          # Localizable.xcstrings, Assets
```

## API

**[Open Library](https://openlibrary.org/developers/api)** — free, no key required.

- Search: `GET https://openlibrary.org/search.json?q=<query>&fields=...`
- Cover images: `https://covers.openlibrary.org/b/isbn/<isbn>-M.jpg`

## Requirements

- iOS 17+
- Xcode 15+
- No third-party dependencies

## Localization

Supports **English** and **Turkish** via `Localizable.xcstrings`.
