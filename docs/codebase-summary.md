# Codebase summary

This document records the current repository implementation. The
[PDR](project-overview-pdr.md) defines product scope; the
[PRD](../tasks/prd-seemate-ai.md) defines detailed requirements and acceptance.
Requirements and planned technologies do not imply implementation or validation.

## Implementation status

Snapshot: 2026-12-06. SeeMate AI has Android assistance integrations.
Full MVP acceptance has not been demonstrated.

| Area | Current repository state | Evidence |
| --- | --- | --- |
| Assistance feature | Recognition, target search, OCR and spoken feedback | [Assistance screen](../lib/features/assistance/presentation/assistance_screen.dart) |
| Presentation state | Riverpod 2 provider/notifier with replaceable adapters | [Assistance providers](../lib/features/assistance/presentation/assistance_providers.dart) |
| Online object analysis | Dedicated HTTPS transport, explicit consent, Wi-Fi policy, aiohttp/Gemini proxy and PostgreSQL quota. Render Oregon passed a sample request; mobile HTTPS validation remains open | [ON10 evidence](evaluation/online/render-free-deployment.md) |
| Localization | English and Vietnamese ARB resources | [English resources](../lib/shared/i18n/arb/app_en.arb) |
| MVP assistance flows | Android camera, detection/search, frame-relative positions, OCR, speech and local preferences are wired | [Feature directory](../lib/features/), [Dependencies](../pubspec.yaml) |
| Product validation | Offline recognition, Vietnamese voice resources, model performance, and target-user accessibility acceptance remain unverified | [PRD acceptance criteria](../tasks/prd-seemate-ai.md#3-user-stories) |

The MVP aims to help Vietnamese-speaking blind/low-vision users find everyday
objects and read printed text using local recognition and spoken feedback.
The inherited city-loading demo has been removed. Selected technical directions and remaining
evidence are tracked in the [PRD decision register](../tasks/prd-seemate-ai.md#96-open-decisions-and-validation-gaps).

## Inherited infrastructure and product gaps

- GetIt/Injectable composes use cases, repositories, and services. Focused
  providers expose dependencies to Riverpod; GoRouter constructs `AssistanceScreen`
  under the app's `ProviderScope`.
- Dio, cache/Hive, connectivity, and an offline HTTP-write queue are available.
  Queue replay is not offline object detection or OCR, and camera frames must
  not be routed through it.
- Session and token helpers exist, but there is no authentication feature.
  `SecureStorageService` currently uses an in-memory map, not platform-backed
  persistent secure storage. Accounts are outside the MVP scope.
- Permission wrappers, camera and microphone sessions are integrated. Model
  resources must be packaged and offline voice readiness is checked.
- Shared widgets, design tokens, English/Vietnamese localization, and a Widgetbook catalog
  are present. Vietnamese non-visual task completion and TalkBack acceptance
  have not been demonstrated.
- [Bootstrap](../lib/app.dart) uses an empty analytics composite and does not
  initialize Firebase/PostHog telemetry.

See [module guides](module-guides.md) for the actual service APIs and
[system architecture](system-architecture.md) for the separately labeled
camera/AI target design.

## Existing verification coverage

The repository contains assistance and router/widget tests, selected
service/shared-widget tests, and setup-tooling tests. Their presence is not a
claim of a passing current test run or full MVP acceptance.
The [CI workflow](../.github/workflows/dart.yml) generates code, runs `dart analyze`,
and builds a staging APK; `flutter test` is commented out. Release builds
currently use debug signing in [Android configuration](../android/app/build.gradle).
CI triggers on pushes to `development` or tags matching `v1.*`; no pull-request
trigger is configured. The [evaluation protocol](evaluation-protocol.md) now
defines the planned scoring and evidence procedure; it has not been executed
and does not establish MVP validation.

## Identity

- Product: SeeMate AI
- Android app label: `SeeMate AI`
- Dart package: `flutter_agentic_starter`
- App ID: `dev.example.flutteragenticstarter`
- Organization: `Example`

The launcher label and icon are SeeMate AI. The Dart package and Android app
ID retain the starter identifiers.
Android currently inherits `flutter.minSdkVersion` rather than explicitly
pinning the proposed API 29 minimum; target-device support still needs validation.

## Structure

```text
lib/
├── app.dart
├── main.dart
├── main_staging.dart
├── main_production.dart
├── core/
│   ├── analytics/
│   ├── auth/
│   ├── cache/
│   ├── connectivity/
│   ├── di/
│   ├── network/
│   ├── permissions/
│   └── router/
├── features/
│   ├── assistance/
│   ├── object_detection/
│   ├── text_reading/
│   ├── speech/
│   └── settings/
└── shared/
    ├── i18n/
    └── widgets/
```

## Reactive owners

| Owner | Public state / updates | Lifetime |
| --- | --- | --- |
| `AssistanceNotifier` | `assistanceNotifierProvider`: `AssistanceState` | App `ProviderScope` |
| `SessionManager` | `isActive`, `events` | App singleton |
| `ConnectivityService` | `isOnline`, `isOffline`, `onlineChanges` | App singleton |
| `OfflineQueueService` | `pendingCount` | App singleton |
| `PermissionViewModel` | `statuses` | Consumer-owned |

The assistance notifier coordinates adapters through domain contracts.

Generated registration lives in `lib/core/di/get_it.config.dart` and must only
be changed through source annotations plus build runner.

Shared service getters such as `isActive`, `pendingCount`, and `statuses` are
not Riverpod subscriptions. Only their explicitly exposed streams emit updates;
UI adapters must use an appropriate event source or explicit state owner.

## Planned banknote recognition

YOLO26 Vietnamese Money is the selected model for the proposed offline banknote mode. Evaluate `best.onnx` first, with `best.pt` for reference/export. The isolated Android ONNX spike, Dart adapter and temporal domain logic now exist; the main UI now exposes a banknote mode for internal integration evaluation. Artifact revision/hash and mapping are audited. Licensing, camera/image parity, quality and full integration remain pending. See [audit evidence](evaluation/banknote/README.md). See [feature specification](../tasks/prd-vietnamese-banknote-recognition.md).

An isolated camera evaluation screen is available at `lib/main_banknote_evaluation.dart` with its own providers and nine localized denomination labels. The separate evaluation entrypoint remains for diagnostics; the main assistance UI also now has a banknote mode.

Integration uses banknoteRecognitionProvider, a lazy owned recognizer factory, the existing camera session dispatcher and borrowed shared speech coordinator. Stop/mode/lifecycle invalidate evidence, new results are typed and money remains outside ObjectKey. Internal model-enabled build suffix `.banknoteinternal` packages all models and matched ORT; default builds report missing banknote model.


## Incremental assistance UX update (2026-11-30)

The existing assistance screen now keeps its four mode actions visible, places
an outline hold/release microphone over the preview, and shares Stop/Resume
state. TalkBack activation can start/finish recording without holding. Offline
STT separates finish-with-result from cancellation. Added command aliases,
prompted target search, help and settings/rate commands reuse current handlers
and persisted preferences. Settings rate updates are serialized and do not get
overwritten by a stale screen draft. See [improvement tasks](../tasks/tasks-seemate-ux-improvements.md)
for acceptance and remaining physical-device checks; source changes are not
TalkBack or target-user validation evidence.

Device-feedback revision removes the dedicated bottom stop bar: the full preview
is a microphone hit area, quick touch pauses and holding records. Feedback stays
paused until explicit resume/action. CameraPreview retains its native aspect
ratio in a fixed viewport across modes. Banknote UI is minimal and stable current
frames allow a configurable two-second automatic re-announcement. Physical-device
confirmation of this revision remains pending.
