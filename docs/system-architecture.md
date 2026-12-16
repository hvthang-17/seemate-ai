# System architecture

The Android app coordinates object recognition and search, OCR, banknote
recognition, Vietnamese speech and local settings. Configured builds also
support online object analysis and search. See the [codebase summary](codebase-summary.md)
for current validation gaps.

## Feature flow and state ownership

[AssistanceScreen](../lib/features/assistance/presentation/assistance_screen.dart)
watches `assistanceNotifierProvider` and invokes notifier actions. The notifier
owns typed assistance state and calls replaceable detector, OCR and speech
contracts. `banknoteRecognitionProvider` owns denomination results and
`onlineDetectionProvider` owns the active online request and its result.

Widget-only interaction state stays local. Feature state lives in Riverpod;
shared infrastructure uses GetIt. Choose provider lifetimes explicitly and
release owned resources with `ref.onDispose`. Routes do not create provider scopes.

## App composition

[Bootstrap](../lib/app.dart) initializes Hive, Injectable, cache, connectivity,
offline queue and error handlers before mounting `ProviderScope`. Android
provider overrides select the camera, detector, banknote recognizer factory,
OCR, speech, voice-command and local-preference adapters. Analytics uses an
empty composite provider.

[Android Gradle configuration](../android/app/build.gradle) selects native
implementations by model directory. Without those properties, the build
uses `noDetection`, `noBanknote` and `noVoiceCommands` handlers. ML Kit OCR and
Android TTS remain in the main source set. TTS checks for an installed offline
Vietnamese voice. The [integrated build](evaluation/banknote/integrated-test.md)
packages all three models and a verified ONNX Runtime shared with Sherpa.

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

## Camera and AI assistance

[AssistanceCameraPanel](../lib/features/assistance/presentation/assistance_camera_panel.dart)
uses route visibility, app lifecycle and the active mode to start or pause the
camera. The auto-disposed [camera provider](../lib/features/assistance/presentation/assistance_camera_providers.dart)
owns one [CameraSessionController](../lib/core/camera/camera_session_controller.dart).
It checks permission before opening the camera, bounds frame processing and
uses session IDs to reject stale frames.

```mermaid
flowchart TD
    UI["Accessible touch controls / TalkBack"] --> N["Assistance notifier and typed mode state"]
    STT["User-initiated Vietnamese voice command"] --> N
    N --> MODE["Shared camera session by active mode"]
    MODE -->|Stream| DET["MediaPipe / EfficientDet-Lite0"]
    MODE -->|Stream| MONEY["ONNX banknote recognizer / stability"]
    MODE -->|Capture| OCR["ML Kit OCR"]
    MODE -->|Approved online request| WEB["One JPEG via proxy to Gemini"]
    DET --> RULES["Confidence / target matching / left-center-right / stability"]
    RULES --> AUDIO["Interruptible speech and duplicate suppression"]
    OCR --> AUDIO
    MONEY --> AUDIO
    WEB --> AUDIO
    AUDIO --> TTS["Installed offline Vietnamese TTS voice"]
    RULES --> RESULT["Typed result state"]
    OCR --> RESULT
    MONEY --> RESULT
    WEB --> RESULT
    RESULT --> UI
    N -->|"Stop reading"| AUDIO
```

The [assistance notifier](../lib/features/assistance/presentation/assistance_providers.dart)
announces stable objects from left to right or a match for the selected target.
OCR processes a single captured frame. Mode changes and suspension invalidate
the interaction session, cancel pending OCR and online work, and stop speech.
The shared speech coordinator handles playback priority and duplicate suppression.

## Banknote integration

The [banknote notifier](../lib/features/banknote_recognition/presentation/banknote_recognition_provider.dart)
creates the recognizer lazily and releases it on suspension, stop, voice input
or disposal. [BanknoteStability](../lib/features/banknote_recognition/domain/banknote_stability.dart)
requires fresh, stable observations to repeat a denomination automatically
after two seconds. Multiple notes do not produce a denomination.

## Online object analysis and search

The [search router](../lib/features/assistance/domain/object_search_route.dart)
keeps the 16 supported classes on device. Other named targets and explicit
online analysis use the [online action](../lib/features/assistance/presentation/online_assistance_actions.dart)
when an endpoint is configured. Online access defaults to off and Wi-Fi only.
Approving the consent dialog saves the setting. The user then requests the
action again.

The [online notifier](../lib/features/online_detection/presentation/online_detection_provider.dart)
checks consent and network policy before capture and again before upload.
It cancels active work when the policy blocks it. A dedicated Dio client
sends one fresh JPEG and an optional target to the [Gemini proxy](../server/README.md)
without logging, caching or queuing the payload. The HTTPS demo uses PostgreSQL
for quota timestamps. OCR, banknotes and speech stay on device.

Physical-device, TalkBack, network and quality checks remain open in the
[PRD decision register](../tasks/prd-seemate-ai.md#96-open-decisions-and-validation-gaps)
and [HTTPS deployment guide](evaluation/online/render-free-deployment.md).
