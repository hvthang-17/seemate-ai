# Module guides

These guides describe the current starter-derived foundation, not completed
SeeMate AI assistance features. Product requirements are in the
[PRD](../tasks/prd-seemate-ai.md); current gaps are listed in the
[codebase summary](codebase-summary.md#implementation-status).

## Assistance

[AssistanceScreen](../lib/features/assistance/presentation/assistance_screen.dart)
watches [AssistanceNotifier](../lib/features/assistance/presentation/assistance_providers.dart).
The notifier coordinates recognition, target search, OCR and speech through
replaceable contracts. [Bootstrap](../lib/app.dart) selects Android adapters.
The inherited city demo has been removed.

## Session

`SessionManager.isActive` is the source of truth for the current session. A new
process starts with no active session. `startSession`, explicit logout, and inactivity
expiry update it synchronously; the event stream remains for one-shot
expiry/logout coordination.

There is no sign-in screen or account workflow. `TokenManager` delegates to
`SecureStorageService`, whose current implementation is an in-memory map cleared
on process restart, despite its name. It is not persistent platform secure
storage. Authentication is outside the SeeMate AI MVP.

## Connectivity and offline writes

`ConnectivityService.isOnline` reflects network-interface availability and
`isOffline` is its inverse. This is not an internet-reachability guarantee.

`OfflineQueueService` stores eligible failed writes in Hive. It subscribes to
online changes, replays FIFO on reconnect with a fresh token, exposes
`pendingCount`, and disposes its subscription and box.

`isOnline`, `isOffline`, and `pendingCount` are plain getters; connectivity
changes are exposed through `onlineChanges`. Reading a mutable getter in a
provider does not make it reactive. The queue supports HTTP writes, not offline
AI; do not enqueue camera images, OCR output, or recorded speech.

## Permissions

`PermissionViewModel.statuses` maps app permission enums to current status.
The view model checks, requests, and rechecks known permissions when the app
resumes. Consumers that create it must call `dispose` so its lifecycle observer
is removed.

`statuses` is a plain map getter. The wrapper does not provide a camera preview,
microphone session, or inference lifecycle. Camera and microphone integrations have their own lifecycle owners.

## Bootstrap, telemetry, and local data

The [bootstrap](../lib/app.dart) initializes Hive/cache, connectivity, offline
queue and error handling before mounting the app. Analytics uses an empty
composite; Firebase and PostHog telemetry are not initialized.

Local assistance preferences use SharedPreferences through the settings
repository. Model packaging and device evaluation are described in the
[Android evaluation guide](evaluation/text_speech/n3-03-voice-commands.md).

## Request cancellation

Use `RequestCancellationMixin` only on a concrete view model that issues
cancellable Dio requests. Call its `dispose` from the owning widget or scope.
Do not add a base view-model hierarchy.

The mixin is an inherited Dio helper. It is
not a ready-made Riverpod cancellation solution: provider-owned async work
needs explicit cancellation/late-result handling tied to its lifetime.

## Adding a Riverpod-backed feature

1. Define a provider or notifier with the narrowest necessary lifetime.
2. Expose immutable state, using `AsyncValue` for asynchronous work.
3. Derive values in providers rather than duplicating mutable state.
4. Dispose every owned connection with `ref.onDispose` or its service owner.
5. Add a focused test for state transitions and cleanup.
