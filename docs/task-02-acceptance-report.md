# QueueLess RabTech Task 02 Acceptance Report

## Acceptance source

This report maps the RabTech criteria supplied in the user's request. No separate rubric file was present in the workspace. Status labels distinguish automated verification from physical-device and backend evidence.

## Implementation audit

- My Queues, Create Request, and Request Details are present and connected by navigation.
- Requests are written to SQLite before sync. New rows start `local_only`; legacy/default `pending` rows are still queried.
- Sync uses connectivity plus a Dio `/health` check, then posts the same idempotency key. Same-request concurrent retries share one in-flight operation.
- Accepted response validation gates token persistence. Offline, connection loss, malformed responses, and 5xx do not set a token; HTTP 409 maps to conflict.
- A connectivity transition back online triggers sync. Dashboard Sync and per-request Retry remain available.
- The `Previous` tab currently displays conflicts; this is a known UI mapping gap.
- The dashboard last-synced value comes from persisted `lastSyncedAt`, not the time of a sync attempt.
- No backend exists or is configured. The submitted APK has an empty `QUEUELESS_API_URL` and cannot perform live sync.

## Sync state flow

```mermaid
stateDiagram-v2
    [*] --> local_only: Save to SQLite
    local_only --> local_only: Offline or health check unavailable
    local_only --> syncing: Network available and GET /health succeeds
    pending --> pending: Offline or health check unavailable
    pending --> syncing: Network available and GET /health succeeds
    failed --> failed: Retry while offline or backend unreachable
    failed --> syncing: Retry while backend is reachable
    syncing --> synced: Valid accepted response with real queue_token
    syncing --> failed: Connection loss, timeout, HTTP error, or malformed response
    syncing --> conflict: HTTP 409
    conflict --> syncing: Retry while backend is reachable
    conflict --> failed: Retry fails with a non-409 error
    synced --> [*]
```

`pending` remains supported for legacy or explicitly queued rows. `syncAll` processes `local_only`, `pending`, and `failed`; per-request retry also accepts conflicts. Server-side idempotency is still required across restarts and devices.

## Criterion-by-criterion status

| Criterion | Status | Evidence and boundary |
|---|---|---|
| Three screens and navigation | PARTIAL | Screens render; Back behavior tested. Full dashboard-to-create-to-details flow has not been run on a device. Previous currently maps to conflicts. |
| Loading, empty, error, offline, success states | PARTIAL | Empty, offline details, and no-token states tested. Loading/error database UI and local-save success flow are not all tested end to end. |
| SQLite persistence after restart | PARTIAL | File-backed database close/reopen test passes. Android process force-stop/relaunch remains a device test. |
| Explicit sync statuses | PASS (client logic) | New rows are `local_only`; `pending`, `syncing`, `synced`, `failed`, and `conflict` are handled. |
| Retry and idempotency | PASS (client logic) | Sequential retry preserves key; concurrent retries coalesce to one POST. Backend deduplication is not tested. |
| Token only after actual acceptance | PARTIAL | Mocked accepted response stores a token; failure/offline/conflict/malformed paths do not. No actual backend acceptance was observed. |
| Process termination and restart | PARTIAL | Database reopen is automated; real Android process termination is not tested. |
| Rotation state preservation | PASS (Flutter restoration test) | Form values are restored after widget-tree recreation. Physical rotation remains untested. |
| Unsaved Back navigation | PASS (widget test) | Keep editing preserves input; Discard returns to the prior route. |
| Narrow layout and keyboard overlap | PASS (widget simulation) | 320x640 viewport plus keyboard inset test passes; real device IME behavior is untested. |
| Offline network simulation | PASS (fake connectivity) | Local row remains `local_only`, with no token or backend request. |
| Slow network and connection loss | PASS (fake Dio adapter) | Delayed POST remains `syncing`; connection error retains row as failed without token. |
| Reconnection | PASS (sync-service simulation) | Connectivity toggle retries the same local row/key. App listener is implemented; physical network transition is untested. |
| Failed request and retry | PASS (fake Dio adapter) | 503 then accepted retry succeeds with the original idempotency key. |
| Duplicate submission prevention | PASS (client simulation) | Two concurrent retries for one request ID produce one in-flight POST. Live server deduplication is untested. |
| Android device/emulator execution | NOT TESTED | APK was built, but no device or emulator run occurred. |
| Live backend synchronization | NOT TESTED | No backend URL/service; no real token was issued or observed. |
| Screenshots and recorded video | NOT TESTED | No screenshots or video were captured. The separate demo script is a script only. |
| Runnable source and APK artifact | PASS | Complete source is in the project root; debug APK path and size are below. |

No criterion is presented as physical-device or live-backend verified. Known incomplete areas are classified PARTIAL or NOT TESTED above.

## Device testing matrix

No physical-device rows have been executed. The automated status is listed separately from device execution.

| Scenario | Manual procedure and expected result | Automated status | Device status |
|---|---|---|---|
| Offline mode | Disable network, create request, verify Saved/local_only and no token | PASS | NOT TESTED |
| Reconnection | With backend-configured APK, restore network; request should sync and show backend token | PASS with mock only | NOT TESTED |
| App restart | Force-stop/relaunch without clearing data; request/key remains | PARTIAL: file DB close/reopen | NOT TESTED |
| Duplicate retry | Rapid Retry; backend should return one logical request for same key | PASS: client concurrency simulation | NOT TESTED |
| Backend failure | Cause timeout/5xx; row remains failed and tokenless, retry available | PASS: Dio fakes | NOT TESTED |
| Slow network | Delay response; confirm syncing until response | PASS: delayed adapter | NOT TESTED |
| Narrow screen | Use about 320 logical px width; no overflow, form scrolls | PASS: widget simulation | NOT TESTED |
| Keyboard overlap | Focus notes with keyboard open; scroll to Save | PASS: inset simulation | NOT TESTED |
| Rotation | Rotate while form contains text; fields restore | PASS: restoration test | NOT TESTED |
| Back navigation | Keep editing preserves text; Discard exits form | PASS: widget test | NOT TESTED |

## Exact APK installation and manual test

Prerequisites: Android device with USB debugging, authorized `adb`, and the built APK.

1. From the project root run `adb devices` and confirm the device is listed as `device`.
2. Install the debug APK: `adb install -r .\build\app\outputs\flutter-apk\app-debug.apk`.
3. Launch QueueLess from the device launcher and confirm the dashboard appears.
4. Enable Airplane mode in Quick Settings.
5. Tap Create new request. Enter `Hospital`, `City Care Hospital`, `Demo Customer`; tap Save request.
6. Confirm Details shows the local ID, `local_only`/unconfirmed state, and `Not confirmed yet`, with no token.
7. Back to My Queues, open Saved, and reopen the request.
8. Force-stop and relaunch without clearing data:

   ```powershell
   adb shell am force-stop com.pattan.queueless
   adb shell monkey -p com.pattan.queueless 1
   ```

9. Confirm the request is still Saved and tokenless. Do not clear app data or uninstall before this check.
10. Repeat on a narrow device. Focus Notes, scroll with the keyboard open, rotate, and verify text restoration and Save reachability.
11. Test Back with dirty form: choose Keep editing and verify input remains; repeat and choose Discard.

The submitted APK has no API base URL. Wi-Fi restoration alone will not reach a backend. Build another APK with `--dart-define=QUEUELESS_API_URL=https://<test-host>` for live sync testing.

## Backend contract and limits

Current client calls:

- `GET /health`, requiring any 2xx response.
- `POST /queue-requests` with `idempotency_key`, `service_category`, `location`, `customer_name`, and nullable `notes`.
- Accepted JSON response contract includes `request_id`, `status: "accepted"`, non-empty `queue_token`, numeric `server_version`, and parseable `accepted_at`. The client validates status/token/version/time; it does not validate `request_id`.
- HTTP 409 maps to conflict. Backend must deduplicate using `idempotency_key`.

The app does not fetch customer request lists from a backend. No live endpoint, authentication, deployed URL, or server-issued token was tested. **Live synchronization is NOT TESTED.**

## Drift warning investigation

The earlier warning came from the persistence test fixture opening an unused in-memory database while the file-backed restart test opened another database. The fixture was changed so the restart test opens no extra in-memory instance, closes the first file connection before reopening, and closes/deletes resources in `finally`. Final `flutter test` output had no multiple-database warning.

## Automated validation

- `flutter pub get`: passed.
- `dart run build_runner build --delete-conflicting-outputs`: passed and generated `lib/core/database/app_database.g.dart`. build_runner 2.17.1 warns that this legacy flag is ignored; generation completed.
- `dart format lib test`: passed.
- `flutter analyze`: passed, no issues found.
- `flutter test`: **17 tests passed**, no Drift multiple-database warning.
- `flutter build apk --debug`: passed after lifecycle and synchronization changes.

## Artifact and evidence status

- APK: `C:\Projects\queueless\build\app\outputs\flutter-apk\app-debug.apk`
- APK size: **201,697,853 bytes** (201.70 MB decimal; approximately 192.26 MiB).
- Complete runnable source project: `C:\Projects\queueless`.
- Screenshots: none captured.
- Video: none recorded; see `docs/task-02-offline-demo-script.md` for the recording script.
- Android device testing: NOT TESTED.
- Live backend testing: NOT TESTED.

**Automated/source validation: PASS. Android device acceptance: NOT TESTED. Live backend acceptance: NOT TESTED.**
