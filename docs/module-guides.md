# Module guides

These guides cover the Android assistance modules and inherited services.
Product requirements are in the [PRD](../tasks/prd-seemate-ai.md). Current gaps are listed in the
[codebase summary](codebase-summary.md#implementation-status).

## Assistance

[AssistanceScreen](../lib/features/assistance/presentation/assistance_screen.dart)
watches [AssistanceNotifier](../lib/features/assistance/presentation/assistance_providers.dart).
The notifier coordinates recognition, target search, OCR and speech through
replaceable contracts. [Bootstrap](../lib/app.dart) selects Android adapters.
The [shared camera session](system-architecture.md#camera-and-ai-assistance)
routes streamed frames to object detection or banknote recognition.
OCR runs on capture and can read the captured text again.

The [microphone control](../lib/features/assistance/presentation/voice_command_button.dart)
covers the camera viewport. Tap to pause feedback without recording. Hold to
start a command, wait for the ready vibration, then speak and release.
With TalkBack, activate once to start and again to finish. Stop reading is a
separate accessibility action. Touch controls remain available without Zipformer.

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

## Online detection

`onlineDetectionRepositoryProvider` reads `SEEMATE_ONLINE_DETECT_URL` at
build time. A missing or invalid URL leaves the repository unavailable.
The [dedicated Dio repository](../lib/features/online_detection/data/dio_online_detection_repository.dart)
accepts HTTPS at `/v1/detect` and a configured HTTP host on port 8787 for
[LAN tests](evaluation/online/lan-apk.md). It bypasses the starter HTTP stack.
The [network policy](../lib/features/online_detection/presentation/online_policy.dart)
uses Android network events and saved consent. See the
[request flow](system-architecture.md#online-object-analysis-and-search) and
[HTTPS build guide](evaluation/online/render-free-deployment.md).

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

[AssistancePreferencesNotifier](../lib/features/settings/presentation/assistance_preferences_provider.dart)
serializes changes from voice commands and settings controls. The settings
repository persists speech, appearance and online policy in SharedPreferences.
See the [integrated Android build guide](evaluation/banknote/integrated-test.md)
for model packaging and device checks.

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
