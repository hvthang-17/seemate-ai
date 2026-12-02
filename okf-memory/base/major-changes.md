---
type: Project Memory
title: Major Changes
description: Significant repository changes agents should know before editing.
tags: [okf-memory, flutter-agentic-starter, major-changes]
timestamp: 2026-12-02T00:00:00+07:00
memory_category: major-changes
merged_through: 2026-11-30
---

# Current Major Changes

* On 2026-11-04, Signals was replaced with Flutter Riverpod 2. The app root now has `ProviderScope` and Home uses a `NotifierProvider`.
* The project is a production-ready Flutter Riverpod starter template with Clean Architecture, GetIt/Injectable DI, GoRouter, Dio, Hive, Firebase/PostHog facades, Material 3, and agent-ready rules.
* The inherited `lib/features/home` city demo was removed on 2026-11-30. Use the assistance, detection, speech, text-reading, and settings features as current implementation references.
* build_runner generated files such as `*.g.dart`, `*.freezed.dart`, and `*.config.dart` must not be edited manually.
* On 2026-06-18, the project added an OKF v0.1 memory bundle at [okf-memory](/index.md).
* On 2026-06-21, Primitive Obsession / Type Safety guidance was added to agent rules, project skills, Cursor rules, and code standards.
* On 2026-07-01, current adaptive, accessibility, localization, performance, tablet, foldable, ChromeOS, iPad, and desktop-window guidance was aligned across project rules and docs.
* On 2026-07-27, the checked-in identity changed to `Flutter Agentic Starter`, `flutter_agentic_starter`, and `dev.example.flutteragenticstarter`.
* SeeMate AI MVP bootstrap registers analytics with no active providers and explicitly disables PostHog auto-initialization in the Android manifest. Device traffic audit remains pending.
* Android build configuration uses Gradle 8.14.3, AGP 8.13.1, and Kotlin 2.2.21 for compatibility with Flutter 3.47.1. Gradle runs with JDK 17 or 21 in the supported configuration.
* N2 inspected the official EfficientDet-Lite0 int8 v1 artifact and recorded its checksum, embedded labels, tensor shapes, and Realme 5i CPU inference benchmark in the baseline feasibility report.
* N1 connected the Android rear-camera preview through Flutter CameraX and added localized permission and camera error recovery. The driver exposes in-memory YUV420 planes for later adapters.
* Staging uses the production logger registration. Every configuration profile must resolve the startup logger before mounting the app.
* N2 connected YUV420 frames to Android MediaPipe Tasks Vision. The UI shows label, confidence and normalized box beneath the preview. Read text mode keeps the preview open and pauses detection. The feasibility report records Windows real-photo probes with the exact int8 model, with one qualifying bottle detection and two misses.
* Android displays SeeMate AI with an adaptive launcher icon and the existing application ID. The first-use guide stores its dismissal locally, plays through offline Vietnamese TTS when available, and can be reopened from Settings.

* Android uses the localZipformer source set with Sherpa-ONNX 2.0.1 for model-enabled builds. Zipformer captures bounded PCM in memory and decodes whole utterances. The model is cached until disposal.
* The temporary microphone transcript screen and Android system recognition comparison were removed once offline Zipformer commands had been evaluated.

* Physical-device UX feedback supersedes dedicated Stop/Resume bar: entire fixed camera viewport is the mic hit target; quick touch pauses, hold records and only explicit action resumes. Preserve icon size/native preview ratio, minimal banknote panel, and fresh stable-frame automatic denomination repeat around2s. No speech-dependent pause fallback.
* User authorized incremental unified-screen UX improvements: hold/release mic with TalkBack toggle, persistent mode controls, shared Stop/Resume, and voice speech-rate settings. Reuse current camera/STT/TTS/preferences; implementation task source is tasks/tasks-seemate-ux-improvements.md. Device accessibility validation remains separate.
* Main assistance UI now integrates a fourth banknote mode with single camera routing, shared TTS, exact voice controls and lazy owned model sessions. Internal `.banknoteinternal` build retains all offline models; user will self-test the APK. Production license/quality gates remain open.
* User confirmed banknote recognition works in the physical-device evaluation app. Specific denominations/sides/trials and speech outcomes were not reported; full banknote quality acceptance remains pending.
* Shared ONNX1.28.2 derived Java/JNI artifact verifies core equality with pinned Sherpa across4ABIs; internal combined runtime smoke passed on Realme. Silence decode produced text, so speech accuracy/false activation remains unverified. Camera evaluation entrypoint installed separately; main routes unchanged. Release notices provenance and banknote quality gate remain unresolved.
* Banknote isolated ONNX runtime and synthetic preprocessing passed on Realme5i Android10; full real-note G1 remains unpassed. Default no-banknote Kotlin compilation verified separately.
* Added pinned YOLO26 banknote audit, Dart domain/stability/adapter and isolated Android ONNX evaluation channel. Full main-screen feature remains behind plan G0/G1. Actual raw output[1,13,8400] requires NMS and lexical class mapping, not enum ordinals.
* Sherpa2.0.1 AAR and ONNX Runtime Android both ship libonnxruntime.so; evaluation build rejects combined banknote+Zipformer flags until ABI compatibility is verified.
* Removed the `/cities-demo` route and city feature, dedicated tests, strings, API path, and generated DI registrations. Current guidance references assistance features instead.
