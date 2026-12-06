# QueueLess

## RabTech Academy Internship — Task 03

QueueLess is an offline-first Flutter application for creating and tracking customer queue requests. Requests are stored in a local Drift/SQLite database first, then synchronized when a configured backend is available.

## Problem statement

People need a clear and reliable way to submit queue requests while tracking their status without depending entirely on a live network connection. QueueLess provides a simple request workflow, persistent local storage, synchronization retry support, and clear feedback about whether an official server token has been issued.

## Features

- Offline-first request creation and persistence
- Active, previous, and saved request sections
- Request details with status, timestamps, notes, and sync information
- Connectivity awareness and synchronization controls
- Persistent light and dark themes
- Persistent onboarding completion
- Responsive layouts for phones and tablets
- Loading, empty, error, and retry states
- Smooth page and card interactions

## Four-screen experience

1. **Onboarding** — Introduces QueueLess and its offline-first value proposition before a single-tap Get Started action.
2. **Home feed** — Displays active, previous, and saved requests with status badges, connectivity information, and synchronized/request actions.
3. **Item details** — Shows complete request information, official token status, timestamps, sync errors, and retry controls.
4. **User profile** — Presents profile and app preferences, with a persisted Light/Dark mode switch.

## Responsive architecture

The UI uses `MediaQuery`, `LayoutBuilder`, `SafeArea`, `Flexible`, `Expanded`, constrained responsive containers, adaptive padding, and wrapped content. Screens support small phones, standard phones, large phones, and tablet-width layouts without fixed viewport assumptions.

## Theme system

Reusable theme tokens in `lib/core/theme/app_theme.dart` define primary, secondary, background, surface, success, warning, border, radius, elevation, card, input, and typography styling. `ThemeModeNotifier` persists the selected Light/Dark mode through Shared Preferences.

## Technology stack

- Flutter and Dart
- Riverpod state management
- Drift/SQLite local database
- Shared Preferences
- Connectivity Plus
- Dio
- Material 3

## Project structure

```text
lib/
├── core/
│   ├── constants/
│   ├── database/
│   ├── theme/
│   └── widgets/
├── models/
├── providers/
├── screens/
├── services/
├── onboarding_screen.dart
└── main.dart
```

## Installation

```powershell
flutter pub get
flutter run
```

A configured backend can be supplied at build/run time:

```powershell
flutter run --dart-define=QUEUELESS_API_URL=https://your-api.example
```

Without the API define, local offline request creation remains fully usable, and synchronization is disabled until a backend URL is configured.

## Tests

```powershell
flutter analyze
flutter test
```

## Backend contract

The app uses these documented endpoints:

- `GET /health` — checks service availability
- `POST /queue-requests` — submits a locally saved request using an idempotency key

An official queue token is shown only after an accepted response containing a non-empty token. HTTP 409 responses are retained as conflicts. No backend implementation or live service is included.

## Offline verification

1. Enable airplane mode or disable network access.
2. Create a request with a category, location, and customer name.
3. Open Request Details and verify no official token is shown.
4. Return to My Queues and open the Saved section.
5. Relaunch the app and verify that the request remains available locally.

## Screenshots

Place actual application screenshots in `screenshots/` using these names:

```text
screenshots/
├── 01_onboarding.png
├── 02_home_feed.png
├── 03_item_details.png
├── 04_user_profile.png
├── 05_dark_mode.png
└── 06_responsive_layout.png
```

Screenshots should be captured from the running app rather than generated as mockups.

## Task 02 documentation

- [Acceptance report](docs/task-02-acceptance-report.md)
- [Offline demo script](docs/task-02-offline-demo-script.md)

## State management architecture

QueueLess uses Riverpod for application state. Providers watch Drift database streams, connectivity changes, synchronization status, selected queue filters, saved queues, and persisted theme preferences. Business operations remain in `RequestRepository` and `SyncService` rather than UI widgets.

## Database architecture

Drift/SQLite stores queue requests locally in `QueueRequests`. The existing table is also used for persisted saved/favorite state through the `isSaved` column. Database schema migrations preserve existing records while adding the new column.

## Offline-first workflow

- Requests are written locally before synchronization.
- Local data remains readable when disconnected.
- Each request retains an idempotency key for repeat-safe retries.
- Pending, failed, syncing, conflict, and synced states are stored locally.
- Connectivity changes can trigger synchronization after network restoration.
- An official queue token is only displayed after a valid accepted server response.

## Additional documentation

- [State and offline implementation](docs/task-state-offline-implementation.md)
- [State and offline test report](docs/task-state-offline-test-report.md)

## Test commands

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test
```

## REST API integration

QueueLess uses the existing Dio `ApiService` for:

- `GET /health` reachability checks.
- `POST /queue-requests` request submission.
- Centralized `getJson`, `postJson`, and `putJson` operations.
- JSON models, timeout handling, status-code mapping, and `ApiException` messages.

The API base URL is configured with `--dart-define=QUEUELESS_API_URL=https://your-api.example`. No production endpoint or fake data is included.

The existing local Drift database remains the source of request cache and saved queue state. Failed synchronization preserves local records.

## Refresh and pagination

My Queues supports pull-to-refresh through `RefreshIndicator`, which triggers the existing synchronization service and preserves cached data.

No server request-list or pagination endpoint is documented, so real infinite-scroll pagination is not simulated.

## Task 05 documentation

- [API implementation](docs/task-05-api-implementation.md)
- [API test report](docs/task-05-api-test-report.md)

## Production features

- Search, status/category filtering, and sorting for cached queue requests.
- Android local notifications after valid server confirmation.
- Release APK and App Bundle signing prepared using local key properties.
- Offline-first behavior remains preserved for all request operations.

## Android release build

```powershell
flutter build apk --release
flutter build appbundle --release
```

Release artifacts:

- `build/app/outputs/flutter-apk/app-release.apk`
- `build/app/outputs/bundle/release/app-release.aab`

Release signing uses `android/key.properties` and `android/upload-keystore.jks`. Keep both files outside source control.

## Task 06 documentation

- [Production release checklist](docs/production-release-checklist.md)
- [Final testing report](docs/final-testing-report.md)

## Author / contributor

Submitted for RabTech Academy Internship Task 03.
