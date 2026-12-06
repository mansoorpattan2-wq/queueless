# QueueLess Task 02 Offline Demo Recording Script

**Target length:** 3–4 minutes  
**Capture:** Android screen recording with touch indicators if available; keep system notifications and personal data off screen.  
**Artifact:** `build/app/outputs/flutter-apk/app-debug.apk`  
**Mode:** Offline only. The submitted APK was built without an API base URL, so do not imply that reconnection or server acceptance is being demonstrated.

## Before recording

1. Install the APK using the steps in the [acceptance report](task-02-acceptance-report.md).
2. Use a test device or emulator and a fictional customer name.
3. Enable Do Not Disturb and close unrelated apps.
4. Start Android screen recording, then enable Airplane mode. Verify that Wi-Fi and mobile data are off.
5. Make sure QueueLess has not been cleared if you intend to demonstrate a previously saved request; for a clean demo, clear app data before recording and launch once.

## Timed script

| Time | Screen/action | Suggested narration |
|---|---|---|
| 0:00–0:20 | Show Android Quick Settings with Airplane mode on, then launch QueueLess | “This demo shows QueueLess saving a request locally while the device is offline. This request is not a confirmed booking.” |
| 0:20–0:45 | Show My Queues and its offline status; tap **Create new request** | “The queue list is backed by local SQLite. I’m creating a request with the network disabled.” |
| 0:45–1:20 | Enter category `Hospital`, location `City Care Hospital`, and fictional name `Demo Customer`; optionally add a note | “The form validates the required fields. The warning explains that a token is issued only after server confirmation.” |
| 1:20–1:45 | Tap **Save request** and show Request Details | “The app saves first on this device. The detail page shows its local ID and local-only state, and no official token.” |
| 1:45–2:10 | Scroll enough to show details and retry action; tap Retry once while offline | “Retry cannot confirm anything without a reachable configured backend. The local request remains available and unconfirmed.” |
| 2:10–2:35 | Return to My Queues, open **Saved**, open the request card | “The request appears under Saved and can be opened again. No fake queue number is shown.” |
| 2:35–3:10 | Force-stop QueueLess from Android Settings or use ADB, relaunch, reopen Saved and details | “After closing and reopening the app, SQLite still contains the same request. It remains local-only without a token.” |
| 3:10–3:30 | End on details page showing unconfirmed status; stop recording | “Offline persistence is demonstrated. Live synchronization requires a separately configured backend and is not part of this recording.” |

## Optional reconnection segment (only with a real test backend)

Create a separate APK with `--dart-define=QUEUELESS_API_URL=<test-backend-base-url>`. Record the backend’s health response and idempotency-aware request log alongside the app. Save a request offline, restore connectivity to trigger automatic sync (or tap Sync), and show the actual token returned by the server. If there is no deployed test backend and server log, omit this segment; do not substitute a mock token in the app recording.

## Recording checklist

- Airplane mode is visibly enabled during local-save steps.
- Required fields are entered with fictional data.
- Local ID and local-only/unconfirmed messaging are visible.
- No official token is shown during offline steps.
- The request is still present after force-stop and relaunch.
- Narration explicitly separates offline persistence from backend synchronization.
- No personal information or real customer token is exposed.
