# QueueLess

<p align="center">
  <strong>Offline-first queue request management for smarter, simpler waiting.</strong>
</p>

<p align="center">
  RabTech Academy Internship Capstone
</p>

<p align="center">
  <a href="https://github.com/mansoorpattan2-wq/queueless"><img src="https://img.shields.io/badge/GitHub-Repository-181717?style=for-the-badge&logo=github" alt="GitHub Repository"></a>
  <a href="#-installation"><img src="https://img.shields.io/badge/Flutter-3.0+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter"></a>
  <a href="#-technology-stack"><img src="https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android"></a>
</p>

---

## 📱 Overview

**QueueLess** is a cross-platform Flutter application for creating and tracking queue requests. It combines an offline-first Drift/SQLite database with Riverpod state management, connectivity-aware synchronization, REST API support, responsive Material 3 UI, and persisted user preferences.

Requests are saved locally first. Official queue tokens are displayed only after the configured backend accepts and confirms a synchronization request.

---

## ✨ Features

- Offline-first local request creation and retrieval
- Active, previous, and saved request views
- Search, status filtering, category filtering, and sorting
- Detailed request status and synchronization information
- Stable idempotency keys for safe retries
- Automatic and manual synchronization
- Pull-to-refresh request synchronization
- Persisted Light and Dark themes
- Persisted onboarding completion
- Responsive phone and tablet layouts
- Loading skeletons, empty states, network banners, and retry actions
- Android local notifications after accepted synchronization
- Secure local Android release signing configuration

---

## 🧭 Application Screens

| Screen | Purpose |
|---|---|
| **Onboarding** | Introduces QueueLess and explains the offline-first experience |
| **Home Feed** | Displays and manages active, previous, and saved requests |
| **Request Details** | Shows tokens, status, timestamps, notes, sync errors, and retry actions |
| **Create Request** | Saves a new queue request locally before synchronization |
| **User Profile** | Provides app information and persisted theme preferences |

---

## 📚 Internship Task Progress

### ✅ Task 02 — Offline-first Request Management

- Drift/SQLite local persistence
- Local request creation and details
- Pending, failed, syncing, conflict, and synced states
- Connectivity monitoring and repeat-safe retries
- Existing acceptance and offline demo documentation

**Documentation:**

- [Task 02 Acceptance Report](docs/task-02-acceptance-report.md)
- [Task 02 Offline Demo Script](docs/task-02-offline-demo-script.md)

### ✅ Task 03 — UI, Responsiveness & Theme System

- Four-screen responsive application experience
- Material 3 theme tokens
- Light/Dark mode persistence
- Reusable cards, buttons, fields, badges, loading, and empty states
- Smooth transitions and micro-interactions

### ✅ Task 04 — State Management & Offline Storage

- Riverpod providers for requests, saved queues, pending synchronization, filters, and themes
- Persisted `isSaved` state in the existing `QueueRequests` table
- No duplicate favorites database table
- Safe database schema migration

**Documentation:**

- [State & Offline Implementation](docs/task-state-offline-implementation.md)
- [State & Offline Test Report](docs/task-state-offline-test-report.md)

### ✅ Task 05 — REST API Integration & Network Handling

- Dio-based GET, POST, and PUT operations
- Configurable API base URL
- JSON submission and acceptance models
- Centralized timeout, network, unauthorized, conflict, server, and malformed-response handling
- Pull-to-refresh synchronization
- Offline-preserving error behavior

**Documentation:**

- [API Implementation](docs/task-05-api-implementation.md)
- [API Test Report](docs/task-05-api-test-report.md)

### ✅ Task 06 — Production Android Release

- Search, status/category filtering, and sorting
- Android notification support for accepted request synchronization
- Android application label and package configuration
- Local upload keystore and release signing configuration
- Release APK and App Bundle generation

**Documentation:**

- [Production Release Checklist](docs/production-release-checklist.md)
- [Final Testing Report](docs/final-testing-report.md)

---

## 🏗️ Architecture

```text
UI Screens
    │
    ▼
Riverpod Providers
    │
    ├── RequestRepository ── Drift / SQLite
    ├── SyncService ──────── ApiService / Dio
    ├── Connectivity ──────── Network status
    └── NotificationService ─ Android notifications
```

### State Management

Riverpod owns request streams, connectivity-derived state, saved queues, pending synchronization, filters, sorting, search, refresh feedback, and theme state. UI widgets delegate mutations to repository and service layers.

### Database Design

QueueLess uses one Drift `QueueRequests` table as the source of truth for:

- Request information
- Synchronization status
- Server token and version
- Idempotency key
- Timestamps and sync errors
- Persisted saved/favorite state

Database schema migrations preserve existing records while adding supported columns.

### Offline-First Workflow

1. A request is written to SQLite first.
2. A stable idempotency key is retained for retries.
3. The request remains accessible without network access.
4. Synchronization runs automatically or manually when connectivity is available.
5. An official token is displayed only after a valid accepted server response.

---

## 🔌 REST API

The existing API contract uses a build-time base URL:

```powershell
flutter run --dart-define=QUEUELESS_API_URL=https://your-api.example
```

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/health` | Check backend reachability |
| `POST` | `/queue-requests` | Submit a locally stored request |

No live production backend or fake API endpoint is included. Synchronization remains disabled until a real compatible backend is configured.

For API implementation details, see [Task 05 Documentation](docs/task-05-api-implementation.md).

---

## 🛠️ Technology Stack

- Flutter and Dart
- Riverpod
- Drift / SQLite
- Dio
- Connectivity Plus
- Shared Preferences
- Flutter Local Notifications
- Material 3
- Android Gradle / Kotlin

---

## 📂 Project Structure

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

test/
├── api_service_test.dart
├── database_repository_test.dart
├── sync_service_test.dart
└── widget_test.dart

docs/
├── task-02-acceptance-report.md
├── task-02-offline-demo-script.md
├── task-state-offline-implementation.md
├── task-state-offline-test-report.md
├── task-05-api-implementation.md
├── task-05-api-test-report.md
├── production-release-checklist.md
└── final-testing-report.md
```

---

## 🚀 Installation

### Requirements

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Android SDK
- Optional: Android emulator or physical device

### Run Locally

```powershell
cd C:\Projects\queueless
flutter pub get
flutter run
```

### Run with an API

```powershell
flutter run --dart-define=QUEUELESS_API_URL=https://your-api.example
```

Without `QUEUELESS_API_URL`, QueueLess remains fully usable for local offline request creation and cached reading.

---

## 🧪 Testing

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test
```

The test suite covers database persistence, saved queues, provider state, request creation, offline reading, synchronization retries, REST success/error responses, JSON serialization, connectivity loss, and timeout handling.

Full verification details are available in [Final Testing Report](docs/final-testing-report.md).

---

## 📦 Android Release Build

The release configuration uses a local production keystore and `android/key.properties`. Signing secrets are excluded from Git.

```powershell
flutter build apk --release
flutter build appbundle --release
```

### Release Artifacts

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- App Bundle: `build/app/outputs/bundle/release/app-release.aab`

No Android device or emulator was available for final installation testing. Installation commands are included in [Production Release Checklist](docs/production-release-checklist.md).

---

## 📸 Screenshots

Actual application screenshots should be placed in `screenshots/`:

```text
screenshots/
├── 01_onboarding.png
├── 02_home_feed.png
├── 03_item_details.png
├── 04_user_profile.png
├── 05_dark_mode.png
└── 06_responsive_layout.png
```

No screenshots or mockups should be added unless captured from the running application.

---

## 🔐 Authentication and Notifications

### Authentication

No supported login, registration, logout, or session backend exists in the project. QueueLess does not fabricate authentication functionality.

### Notifications

Android local notifications are available for accepted synchronization events. Notification permission is requested during app startup on supported Android versions.

---

## ⚠️ Known Limitations

- A live backend is required for server confirmation and official queue tokens.
- Server-side request pagination is not implemented because no retrieval endpoint or pagination contract is documented.
- Authentication is unavailable without a supported backend contract.
- Manual airplane-mode and physical-device installation verification remain device-dependent.

---

## 👨‍💻 Author

**QueueLess — RabTech Academy Internship**

- GitHub: [mansoorpattan2-wq](https://github.com/mansoorpattan2-wq)
- Repository: [github.com/mansoorpattan2-wq/queueless](https://github.com/mansoorpattan2-wq/queueless)

---

<p align="center">
  Built with Flutter · Designed for offline-first queue management
</p>
