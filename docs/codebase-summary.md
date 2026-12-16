# Codebase summary

This document records the current repository implementation. The
[PDR](project-overview-pdr.md) defines product scope; the
[PRD](../tasks/prd-seemate-ai.md) defines detailed requirements and acceptance.
Requirements and planned technologies do not imply implementation or validation.

## Implementation status

Source review on 2026-12-16. SeeMate AI has Android assistance integrations.
Full MVP acceptance has not been demonstrated.

| Area | Current repository state | Evidence |
| --- | --- | --- |
| Assistance feature | Local recognition, target search, OCR, banknotes and spoken feedback. The online action appears when a backend is configured | [Assistance screen](../lib/features/assistance/presentation/assistance_screen.dart) |
| Presentation state | Riverpod 2 provider/notifier with replaceable adapters | [Assistance providers](../lib/features/assistance/presentation/assistance_providers.dart) |
| Online object analysis | Online access defaults to off with Wi-Fi only selected. Each authorized action sends one fresh JPEG and optional target via a dedicated [client](../lib/features/online_detection/) to the [proxy](../server/README.md). HTTPS demo uses PostgreSQL quotas. Render Oregon passed a sample request; mobile HTTPS validation remains open | [ON10 evidence](evaluation/online/render-free-deployment.md) |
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
[system architecture](system-architecture.md) for the shared camera session and Android adapters.

## Existing verification coverage

Flutter tests cover [assistance and voice gestures](../test/features/assistance/),
[banknote stability and camera routing](../test/features/banknote_recognition/),
[online consent, cancellation and transport](../test/features/online_detection/),
settings, services, widgets and project setup. The [backend suite](../server/tests/)
is separate. The [workflow](../.github/workflows/dart.yml) defines generation,
`dart analyze`, `flutter test` and a staging APK build. All `on` triggers are
commented out. [Android release builds](../android/app/build.gradle) use debug
signing. The [evaluation protocol](evaluation-protocol.md) describes the evidence
still required for acceptance.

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
├── main_banknote_evaluation.dart
├── core/
│   ├── analytics/
│   ├── auth/
│   ├── cache/
│   ├── camera/
│   ├── connectivity/
│   ├── di/
│   ├── network/
│   ├── permissions/
│   └── router/
├── features/
│   ├── assistance/
│   ├── banknote_recognition/
│   ├── object_detection/
│   ├── online_detection/
│   ├── text_reading/
│   ├── speech/
│   └── settings/
└── shared/
    ├── assistance_contracts/
    ├── i18n/
    └── widgets/
```

## Reactive owners

| Owner | Public state / updates | Lifetime |
| --- | --- | --- |
| `AssistanceNotifier` | `assistanceNotifierProvider`: `AssistanceState` | App `ProviderScope` |
| `cameraSessionProvider` | One `CameraSessionController` routes frames by mode | Auto-disposed, releases the session |
| `BanknoteRecognitionNotifier` | `AsyncValue<BanknoteRecognition>` | App scope, recognizer acquired per active session |
| `OnlineDetectionNotifier` | `OnlineState` | App scope, cancels stale requests on policy or session changes |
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

## Banknote recognition

The main screen includes a [banknote mode](../lib/features/banknote_recognition/presentation/banknote_recognition_provider.dart)
for one note at a time across nine denominations. It uses the shared camera and
speech coordinator. Stopping or leaving the mode invalidates accumulated evidence.
The default build reports a missing model. The [internal build](evaluation/banknote/integrated-test.md)
packages YOLO26 `best.onnx`, EfficientDet and Zipformer with a shared ONNX runtime.
[The separate diagnostic](../lib/main_banknote_evaluation.dart) uses `.banknotespike`.
[Artifact and mapping checks](evaluation/banknote/README.md) are recorded.
[Quality, device and distribution checks](../tasks/prd-vietnamese-banknote-recognition.md)
remain open.

## Assistance controls

The assistance screen keeps four local actions visible and adds online analysis
when configured. The preview microphone shares pause/resume state with speech. TalkBack activation can start/finish recording without holding. Offline
STT separates finish-with-result from cancellation. Added command aliases,
prompted target search, help and settings/rate commands reuse current handlers
and persisted preferences. Settings rate updates are serialized and do not get
overwritten by a stale screen draft. See [improvement tasks](../tasks/tasks-seemate-ux-improvements.md)
for acceptance and remaining physical-device checks; source changes are not
TalkBack or target-user validation evidence.

Device-feedback revision removes the dedicated bottom stop bar: the full preview
is a microphone hit area, quick touch pauses and holding records. Feedback stays
paused until explicit resume/action. The preview fills a fixed viewport while
preserving the aspect ratio. Edges may be cropped. Banknote UI is minimal and stable current
frames allow a configurable two-second automatic re-announcement. Physical-device
confirmation of this revision remains pending.
