# QueueLess — Final Testing Report

## Automated validation

Run the following commands from the project root:

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test
```

## Recorded results

- `flutter analyze`: no issues found after the final constructor and notification fixes.
- `flutter test`: 29 tests passed after adding request search/sort provider coverage.
- APK build: successful production APK generated.
- App bundle build: successful release AAB generated.
- APK signing: verified with APK Signature Scheme v2 using the local upload keystore.
- Android installation: not performed because no Android device or emulator was connected.

## APK artifacts

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

## Android signing status

Signing is configured using a local upload keystore and `android/key.properties`. The keystore, passwords, and key properties are excluded by `.gitignore` and are not committed.

## 60–90 second demo script

1. Launch QueueLess on a signed Android APK.
2. Complete onboarding or launch directly if onboarding has already been completed.
3. Show the home feed and connectivity status.
4. Use search, status, category, and sort controls.
5. Create a new request and show that it is saved locally.
6. Open request details and explain that no official token is shown until accepted synchronization.
7. Enable airplane mode and relaunch; show cached requests remain accessible.
8. Restore connectivity and demonstrate Retry Sync or automatic retry.
9. Open profile and switch between light and dark mode.

Do not record this demo until the app is installed on an Android device and the steps are observed.

## Remaining manual verification

- Physical Android installation and launch.
- Notification permission prompt on Android 13+.
- Accepted-backend notification delivery.
- Offline airplane-mode relaunch.
- Runtime network retry behavior.
- Real screenshots and demo recording.
