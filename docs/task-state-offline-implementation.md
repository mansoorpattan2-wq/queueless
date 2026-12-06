# QueueLess — State Management & Offline SQLite Implementation

## Scope

This document describes the State Management and Offline SQLite implementation for QueueLess. Existing Task 02 request synchronization and Task 03 UI functionality are preserved.

## Implementation checklist

- Audited the existing Drift/SQLite queue request table and request repository.
- Audited existing Riverpod providers, synchronization service, connectivity stream, and SharedPreferences theme state.
- Added a persisted `isSaved` column to the existing queue request table instead of creating a duplicate favorites table.
- Added Riverpod saved-request and queue-filter providers.
- Added repository methods for saving, unsaving, and toggling saved queues.
- Added save controls to home cards and request details.
- Preserved stable idempotency keys, offline creation, pending status tracking, and retry synchronization.
- Added database and provider tests.

## State architecture

Riverpod owns application state:

- `requestsProvider` watches the local Drift request stream.
- `savedRequestsProvider` watches persisted saved queues.
- `pendingRequestsProvider` exposes unsynchronized local requests.
- `connectivityProvider` reports device connectivity changes.
- `isOnlineProvider` converts connectivity results into a selectable boolean state.
- `queueFilterProvider` owns active, previous, and saved tab selection.
- `syncBusyProvider` prevents duplicate synchronization actions.
- `themeModeProvider` owns theme state and persists it with SharedPreferences.

UI widgets display provider state and delegate mutations to repositories or services.

## Database architecture

The existing `QueueRequests` Drift table remains the source of truth for local request and saved state. Schema version 2 includes:

- `isSaved`: persisted saved/favorite flag.

Migration behavior:

- New databases create all table columns.
- Existing schema version 1 databases receive `isSaved` through `onUpgrade`.
- No duplicate saved/favorites table is created.

## Offline workflow

1. Create request data locally in `RequestRepository`.
2. Assign a local ID and persistent idempotency key.
3. Store status as `local_only`.
4. Continue reading requests through Drift streams while disconnected.
5. Mark requests for synchronization through the existing `SyncService`.
6. Retry when connectivity returns or the user requests a retry.
7. Only display an official token after an accepted server response.

## Performance

- Drift streams perform asynchronous local reads.
- UI watches narrow providers instead of database internals.
- Synchronization coalesces duplicate retries.
- Repository methods keep writes outside widgets.
