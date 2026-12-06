# QueueLess — Production Release Checklist

## Application audit

### Completed

- Offline-first Drift/SQLite request storage.
- Riverpod state management and persisted theme/onboarding preferences.
- Request creation, details, saved queues, search, status/category filtering, sorting, and synchronization.
- Dio REST integration with centralized exceptions.
- Pull-to-refresh and offline indicators.
- Android local notification support for accepted server confirmations.
- Responsive Material UI and profile settings.

### Missing or unavailable

- Authentication login, registration, logout, and session persistence require a supported backend contract; none exists, so no fake implementation was added.
- No server request retrieval endpoint is documented, so server-side pagination is not implemented.
- No physical Android device or emulator was available for runtime installation testing.
- No screenshots or demo video were fabricated.

### Risks

- Synchronization cannot confirm requests until `QUEUELESS_API_URL` is configured to a real compatible backend.
- Notifications only fire after a valid accepted backend response and Android permission grant.
- The APK currently uses a locally generated upload keystore. Back it up securely outside the repository.

## Android production configuration

- Application ID: `com.pattan.queueless`
- App label: `QueueLess`
- Compile SDK: 37
- Target SDK: Flutter-configured target SDK
- Minimum SDK: Flutter-configured minimum SDK
- Version name/code: `1.0.0+1`
- Release signing: local `android/key.properties` and `android/upload-keystore.jks`
- Signing secrets and keystore are excluded by `.gitignore`.

## Release artifacts

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- App Bundle: `build/app/outputs/bundle/release/app-release.aab`

## Pre-release commands

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build apk --release
flutter build appbundle --release
```

## Installation commands

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\app\outputs\flutter-apk\app-release.apk
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" shell monkey -p com.pattan.queueless -c android.intent.category.LAUNCHER 1
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" logcat -s flutter
```

## Signing verification

```powershell
$buildTools = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Directory | Sort-Object Name -Descending | Select-Object -First 1 -ExpandProperty FullName
& "$buildTools\apksigner.bat" verify --verbose --print-certs build\app\outputs\flutter-apk\app-release.apk
```
