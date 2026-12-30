# Customer Directory

A clean, responsive Flutter SaaS-style admin directory app built for the Teammity Flutter Developer take-home assessment. It consumes the live [DummyJSON Users API](https://dummyjson.com) with server-side search, debouncing, pagination, stale-response protection, offline caching fallback, and automated unit, widget, and API tests.

## Demo Video

A 1 min 05 sec walkthrough recorded from the Android release APK (`720×1600`, H.264 MP4) demonstrating the redesigned customer cards, `Page 1 / 11 → Page 2 / 11` pagination with initials fallback avatars, pull-to-refresh, debounced server-side search (`"john"`), empty search (`"zzzx"` → `"No customers found"`), redesigned customer profile screen with gradient hero banner & quick copy buttons, and the in-app **true-black (`#000000`) dark mode** toggle:

- [Watch / Download Demo Video (`demo/customer_directory_demo.mp4`)](https://github.com/shankarmohandev/customer-directory-flutter/blob/main/demo/customer_directory_demo.mp4)
- [Download Release APK (GitHub Releases)](https://github.com/shankarmohandev/customer-directory-flutter/releases/latest)

## Screenshots

Captured from the Android release APK (`build/app/outputs/flutter-apk/app-release.apk`) running on `Medium_Phone_API_36.1`:

| Customer List (Light) | Customer Profile (Light) | Customer List (True Black) | Customer Profile (True Black) |
| --- | --- | --- | --- |
| ![Customer Directory list light](screenshots/customer_list.png) | ![Customer Profile light](screenshots/customer_detail.png) | ![Customer Directory list true black](screenshots/customer_list_dark.png) | ![Customer Profile true black](screenshots/customer_detail_dark.png) |

| Offline Error State |
| --- |
| ![Offline error state screen](screenshots/offline_error.png) |

## Features

- **Customer List Screen**: Displays circular avatars (with deterministic tinted-initials fallback), full name, email, and company pill badge using `ListView.builder`.
- **Infinite Pagination**: Loads 20 customers on launch, displays a live `Page X / Y` badge in the summary bar, automatically fetches the next page near the bottom of the list while tracking `total` from the API, and provides a clickable `Load more` fallback button at the bottom of the list. Prevents duplicate IDs, overlapping requests, and fetching past the last page.
- **Inline Pagination Recovery**: If loading a subsequent page fails, already-loaded customers remain visible with an inline **Retry** banner that retries the same `skip` offset.
- **Pull-to-Refresh**: Resets pagination to `skip=0` and reloads the active query (normal list or active search). On refresh failure, existing content is preserved and a floating `Snackbar` is shown.
- **Server-Side Search**: Queries `/users/search` with `limit=20` and `skip`, debounced by 350 ms using Dart's `Timer`. Trims input, avoids duplicate requests for identical queries, resets pagination on query changes, and ignores outdated HTTP responses.
- **Customer Detail Screen**: Tapping a customer fetches the latest profile from `/users/{id}` and presents photo, full name, email, phone, company name, job title, and formatted address with copy-to-clipboard buttons, dedicated loading/error/retry states, and back navigation.
- **Material 3 Design**: Indigo primary accent (`#4F46E5`), light slate background (`#F8FAFC`), **true OLED black (`#000000`) dark mode** with `#0C0C0E` elevated cards and `#27272A` hairline borders, subtle in-app sun/moon toggle button persisted via `shared_preferences`, gradient hero banner on the profile screen, and responsive centered layout on wider screens.
- **Offline Cache (Optional Bonus)**: Persists the last successfully loaded unfiltered first page via `shared_preferences`. When a network error happens on initial unfiltered load, cached customers are displayed with an amber **Offline** banner and a **Retry** action that always fetches fresh data from the API.

## Prerequisites

- Flutter SDK `3.41.6` (Dart `3.11.4` or compatible)
- Android SDK / emulator or physical device (for Android runs and release APK builds)
- Xcode & CocoaPods (for iOS builds)

## Getting Started

```bash
flutter pub get
flutter run
```

## Verification Commands

```bash
dart format lib test
flutter analyze
flutter test
```

## Release APK Build

```bash
flutter build apk --release
```

Verified output: `build/app/outputs/flutter-apk/app-release.apk` (49.3 MB).  
Internet permission (`android.permission.INTERNET`) is declared in `android/app/src/main/AndroidManifest.xml` so release builds can make HTTPS API requests.

## API Endpoints

Base URL: `https://dummyjson.com`

| Action | Endpoint |
| --- | --- |
| List customers | `GET /users?limit=20&skip=0` |
| Search customers | `GET /users/search?q=<query>&limit=20&skip=<skip>` |
| Customer details | `GET /users/{id}` |

Only required fields are mapped into typed, null-safe models (`id`, `firstName`, `lastName`, `email`, `image`, `phone`, `address.{address,city,state,postalCode,country}`, and `company.{name,title}`). Requests use `Uri.https` query encoding, HTTP status validation, JSON validation, and a 12-second timeout.

## Project Structure

```text
lib/
  main.dart
  app.dart
  core/
    theme/
      app_theme.dart
      theme_provider.dart
    network/
      api_exception.dart
  features/
    customers/
      data/
        models/
          customer.dart
          customer_page.dart
        services/
          customer_api_service.dart
          customer_cache_service.dart
        repositories/
          customer_repository.dart
      presentation/
        providers/
          customer_list_provider.dart
          customer_detail_provider.dart
        screens/
          customer_list_screen.dart
          customer_detail_screen.dart
        widgets/
          customer_avatar.dart
          customer_empty_view.dart
          customer_error_view.dart
          customer_search_field.dart
          customer_tile.dart
test/
  customer_api_service_test.dart
  customer_list_provider_test.dart
  customer_list_screen_test.dart
screenshots/
  customer_list.png
  customer_list_dark.png
  customer_detail.png
  customer_detail_dark.png
  offline_error.png
demo/
  customer_directory_demo.mp4
```

## Why Provider + ChangeNotifier?

This app has focused, straightforward state (list/search/pagination state and a scoped detail view). `Provider` + `ChangeNotifier`:

- Keeps boilerplate minimal and is easy for any Flutter developer to read and explain.
- Clearly separates widgets (rendering and events) from providers (state transitions and async guards) and the repository/API layer (networking and parsing).
- Enables effortless dependency injection in widget tests by passing a fake `CustomerRepository` into `CustomerDirectoryApp(repository: ...)`.

## Pagination, Debounce & Stale-Response Protection

- **Pagination**: `CustomerListProvider` tracks `_nextSkip`, `_total`, and a `_seenIds` set. Scrolling within `280` px of the bottom triggers `loadMore()`, which is ignored if a load/refresh is already running, a pagination error awaits retry, or all records (`customers.length >= total` or empty page returned) are loaded. Duplicate IDs are skipped before appending.
- **Debounce**: `onSearchChanged()` trims input, cancels any active `Timer`, skips identical active queries, and schedules the search after `350 ms`. The timer is cancelled inside `dispose()`. Clearing search cancels the timer immediately and restores the unfiltered list.
- **Stale-Response Protection**: Each first-page search, clear, retry, or refresh increments `_requestVersion`. Every async callback checks `requestId == _requestVersion` (and `!_disposed`) before mutating state. Older responses arriving out of order are safely dropped.

## Error Handling & Retry Behavior

All exceptions from `http` and JSON decoding are mapped into `ApiException` with safe, user-friendly messages (`noInternet`, `timeout`, `notFound`, `server`, `invalidResponse`, `unknown`). Raw stack traces are never shown to users.

- **Initial failure (no cache)**: Centered error card with icon and **Retry** button.
- **Initial failure (with cached unfiltered page)**: Displays cached customers with an **Offline** badge/banner and a **Retry** button that always fetches fresh data.
- **Refresh failure**: Preserves loaded rows and displays a floating `Snackbar`.
- **Pagination failure**: Preserves loaded rows and displays an inline **Retry** button for the failed page (`skip` is unchanged).
- **Detail failure**: Dedicated error view with **Retry** button and back navigation.
- **Broken/missing avatar image**: Falls back cleanly to deterministic tinted initials.

## Offline Cache Behavior & Limitations

- Uses `shared_preferences` to save only the first page (`skip=0`) of the unfiltered customer list and its save timestamp.
- Search results and subsequent paginated pages are not cached, and pagination is disabled while viewing offline cached data.
- Cache write/read failures are silently ignored so caching never disrupts primary API flows.
- Pulling to refresh or tapping **Retry** always makes a live HTTP request.

## Tests

All 15 automated tests use fake repositories or `http.testing.MockClient` with deterministic data (no internet or remote images required):

- `test/customer_api_service_test.dart`: Search URI/query encoding, nullable JSON parsing, non-200 error mapping, and invalid JSON handling.
- `test/customer_list_provider_test.dart`: Initial load (`skip=0`, `limit=20`), pagination deduplication & overlap prevention, pagination error preservation & same-offset retry, search trimming/debounce/offset reset & stale-response ignoring, API error recovery, and offline cache fallback with fresh retry.
- `test/customer_list_screen_test.dart`: List rendering with initials fallback, error state & Retry recovery, navigation to detail screen with freshly fetched data, empty search `"No customers found"` with **Clear search** recovery, dark/light theme toggle button, and `Page X / Y` + `Load more` pagination control.

Run them with:

```bash
flutter test
```

## Assumptions, Shortcuts & Known Limitations

- **DummyJSON Search Pagination**: DummyJSON supports `limit` and `skip` on `/users/search` and searches across multiple user fields (for example, searching `"john"` matches `"Emily Johnson"` as well as `"John Doe"`).
- **No Connectivity Plugin**: Network availability is determined by actual HTTP requests rather than a connectivity plugin, which avoids false positives on captive portals or connected-without-internet networks.
- **Live Verification Coverage**: The Android release APK built cleanly and was verified on `Medium_Phone_API_36.1` (captured in `demo/customer_directory_demo.mp4` and `screenshots/`), covering live list loading, scroll pagination (`20 → 40`), pull-to-refresh, debounced search (`"john"`), empty search & clear, customer details, clipboard copy, offline error state, and dark mode. Offline cache fallback and stale-response cancellation are verified via automated tests in `test/`.
- **iOS Build Check**: CocoaPods was not on the default shell `PATH` reported by `flutter doctor`, so an iOS archive/simulator build was not executed here.

## Future Improvements

- Add persistent caching for paginated pages and individual customer details (e.g., via SQLite/Drift) if full offline browsing is required.
- Add department/company filter chips and sorting controls.
- Add integration tests (`integration_test`) for end-to-end scroll pagination and detail navigation against a mock local server.
- Add subtle skeleton shimmer placeholders for initial loading.
