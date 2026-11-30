# System architecture

The current Android app coordinates camera recognition, target search, OCR,
Vietnamese speech and local settings. See [evaluation reports](evaluation/text_speech/n3-03-voice-commands.md)
for device evidence and remaining validation.

## Feature flow and state ownership

[AssistanceScreen](../lib/features/assistance/presentation/assistance_screen.dart)
watches `assistanceNotifierProvider` and invokes notifier actions. The notifier
owns typed assistance state and calls replaceable detector, OCR and speech
contracts. Camera sessions bound frame processing and reject stale results.

Widget-only interaction state stays local. Feature state lives in Riverpod;
shared infrastructure uses GetIt. Choose provider lifetimes explicitly and
release owned resources with `ref.onDispose`. Routes do not create provider scopes.

## App composition

[Bootstrap](../lib/app.dart) initializes Hive, Injectable, cache, connectivity,
offline queue and error handlers before mounting `ProviderScope`. Android
provider overrides select the camera, detector, OCR, speech, voice-command and
local-preference adapters. Analytics uses an empty composite provider.

[GoRouter](../lib/core/router/router.dart) builds
`FirstUseGuide(child: AssistanceScreen())` at `/` and settings at `/settings`.
The inherited city demo has been removed. Riverpod owns notifiers; routes do
not inject separate notifier instances. Tests override adapter providers.

## Existing service state and cleanup

- `SessionManager.isActive`: plain session getter, initially false; `events`
  emits expiry/logout events, not every state change.
- `ConnectivityService.isOnline` and `isOffline`: plain getters for network
  interface availability; `onlineChanges` emits changes. This is not a guarantee
  of internet reachability.
- `OfflineQueueService.pendingCount`: Hive queue length.
- `PermissionViewModel.statuses`: permission state with resume rechecks.

Plain getters are not Riverpod subscriptions. Reading a GetIt service's mutable
getter inside a provider does not make it reactive. When a UI needs updates,
adapt an appropriate existing event stream through a provider, or design an
explicit state owner; do not promise events the service does not expose.

Any service that creates a connection stores its cleanup and releases it from
`dispose`. `PermissionViewModel` is consumer-owned, and its creator must call
`dispose` to remove its lifecycle observer. Provider-owned connections use
`ref.onDispose`; a provider borrowing a shared GetIt singleton must not dispose
that singleton on route exit. See [module guides](module-guides.md).

## Target design: camera and AI assistance (not implemented)

The following is the intended runtime flow for future assistance features;
arrows represent processing, not source-code import dependencies. It does not
describe existing classes, folders, registered services, or validated models.
Concrete boundaries and package versions must be confirmed during implementation
using the [PRD decision register](../tasks/prd-seemate-ai.md#96-open-decisions-and-validation-gaps).

```mermaid
flowchart TD
    UI["Accessible touch controls / TalkBack"] --> N["Assistance notifier and typed mode state"]
    STT["User-initiated Vietnamese voice command"] --> N
    N --> UC["Assistance use cases / domain contracts"]
    UC --> CAP["Permission-gated camera session"]
    CAP --> MODE["Bounded frame processing by active mode"]
    MODE --> DET["On-device object detection adapter"]
    MODE --> OCR["On-demand bundled OCR adapter"]
    DET --> RULES["Confidence / target matching / left-center-right / stability"]
    RULES --> AUDIO["Interruptible speech and duplicate suppression"]
    OCR --> AUDIO
    AUDIO --> TTS["Installed offline Vietnamese TTS voice"]
    RULES --> RESULT["Typed result state"]
    OCR --> RESULT
    RESULT --> UI
    N -->|"Stop reading"| AUDIO
```

- Keep domain contracts independent of camera, model runtime, and speech plugins;
  data/platform adapters implement them. GetIt composes dependencies and focused
  providers expose them to Riverpod-owned feature state.
- Grant permission before opening camera/microphone resources. Bound frame work
  so stale frames do not accumulate; OCR runs on request. Async processing does
  not by itself move CPU-heavy inference off the UI isolate; verify scheduling
  and benchmark responsiveness before selecting execution/delegate strategies.
- Use typed modes, results, and failures for resource readiness, denied
  permissions, unsupported objects, low-quality input, and speech availability.
  Surface localized feedback at the widget boundary; do not send frames through
  the starter HTTP cache or offline-write queue.
- Assign explicit owners for camera sessions, inference resources, STT sessions,
  and TTS playback. Stop/release resources on mode changes, backgrounding, and
  disposal as appropriate; reject stale async results after a session ends.
  Auto-dispose alone does not handle application backgrounding.
- Keep Stop reading reachable and speech interruptible. Coordinate TTS, STT,
  and TalkBack; touch alternatives remain available when offline STT is missing.
- Bundle detection/OCR resources, check installed offline Vietnamese voice
  resources, and avoid automatic cloud fallback. The target MVP disables the
  telemetry services listed in the PRD and does not log/store/transmit camera
  frames or log OCR/speech content.

This design requires physical-device camera/voice, TalkBack, offline, quality,
and performance checks before it can be described as implemented or validated.

## Banknote integration

AssistanceMode.banknoteRecognition routes the shared camera session frames to the banknote notifier; object/OCR paths retain their own consumers. A lazy factory owns each ONNX session, released on mode exit/suspend. TTS is borrowed from speechCoordinatorProvider; STT suspends announcements and stale repeats are rejected. The isolated internal build uses verified shared ORT with Sherpa and all model assets; distribution and full quality acceptance remain pending.
