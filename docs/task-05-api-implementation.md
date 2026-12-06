# QueueLess — Task 05 REST API Integration

## API architecture

Task 05 extends the existing `ApiService` without replacing the Drift/SQLite or synchronization architecture. Dio remains the HTTP client. `RequestRepository` remains the local source of truth and `SyncService` remains the retry coordinator.

## Configured API endpoints

The app uses the existing build-time base URL:

- `QUEUELESS_API_URL=https://your-api.example`
- `GET /health` — reachability check
- `POST /queue-requests` — submit an offline request

No live backend endpoint is provided by the repository.

## Operation status

- **GET:** Implemented centrally through `getJson()` and used for `/health` reachability checks.
- **POST:** Implemented through `postJson()` and `submit()` for queue request submission.
- **PUT:** Implemented centrally through `putJson()` for configurable REST resources. No existing application screen or backend contract currently calls it because no PUT endpoint is documented in Task 02.

No fake endpoint or production API URL is configured.

## JSON models

`lib/models/api_models.dart` provides:

- `QueueRequestSubmission.toJson()` for request payloads.
- `QueueRequestAcceptance.fromJson()` with null-safe response validation.
- `QueueRequestAcceptance.toJson()` for normalized synchronization data.

The existing Drift `QueueRequest` remains the database model and is not duplicated.

## Error handling

The API service centralizes:

- Network connectivity failures.
- Connection and receive/send timeouts.
- HTTP 401 unauthorized responses.
- HTTP 409 conflicts.
- HTTP 5xx server failures.
- Invalid HTTP status and malformed JSON responses.

`ApiException` exposes an error type and meaningful user-facing message. Synchronization converts failures into persisted `failed`, `pending`, or `conflict` states.

## Connectivity and offline preservation

Offline requests remain in Drift/SQLite. Synchronization does not remove or overwrite cached records after failures. Connectivity transitions trigger existing synchronization retry behavior.

The home feed displays an offline banner and a refresh feedback banner while preserving locally cached records.

## Refresh behavior

The request feed uses `RefreshIndicator`. Refresh triggers the existing `SyncService.syncAll()` behavior. It does not replace local cached records or claim successful server synchronization while disconnected.

When no backend URL is configured, refresh reports offline mode and continues showing local records.

## Pagination limitation

The existing backend contract does not document a request-list retrieval endpoint or pagination metadata. QueueLess therefore does not simulate pagination or append fake server pages.

When a documented paginated endpoint is added, the implementation strategy is:

1. Add a paginated response model.
2. Add current-page and end-of-list Riverpod state.
3. Guard page requests against duplicate loads.
4. Append server records separately from the Drift cache.
5. Preserve cached records for offline use.

## Loading UI

The initial request loading state uses reusable skeleton cards in `AppLoadingSkeleton`. Existing empty, error, offline, and retry states remain in use.
