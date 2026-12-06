# QueueLess — State & Offline Test Report

## Automated verification commands

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test
```

## Automated coverage

Existing tests cover database insertion, reopening persisted SQLite files, stable idempotency keys, accepted server tokens, offline sync behavior, duplicate retry coalescing, and widget rendering.

The implementation adds coverage for:

- Saved/favorite queue persistence.
- Removing a saved queue.
- Riverpod queue-filter state updates.

## Results

Run after implementation and record actual command output here after the final verification run.

## Automated verification results

- `flutter pub get`: dependencies resolved successfully.
- `dart format lib test`: all source and test files are formatted; no files changed in the final run.
- `flutter analyze`: no issues found.
- `flutter test`: all 19 tests passed.

No airplane-mode verification was performed by automation. Follow the manual guide below on a device or emulator.

## Manual airplane-mode guide

1. Launch QueueLess while network access is available.
2. Observe existing locally stored requests on My Queues.
3. Enable airplane mode on the device or emulator.
4. Close and reopen the application.
5. Verify cached requests remain visible without a backend connection.
6. Create a new request with category, location, and customer name.
7. Open Request Details and verify no official token is shown.
8. Return to My Queues and open Saved after saving the request.
9. Verify the request remains stored after relaunch.
10. Disable airplane mode.
11. Use Retry Sync or wait for the connectivity listener to start synchronization.
12. An official token must appear only after an accepted server response.

## Verification limitations

Airplane-mode behavior must be demonstrated manually on a physical device or emulator. Automated tests verify offline persistence and synchronization logic but do not replace a network-state integration test.
