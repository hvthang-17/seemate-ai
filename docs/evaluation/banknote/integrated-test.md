# SeeMate banknote integrated internal evaluation

Status2026-11-30: main-app integration source implemented;147 full-suite tests plus one additional camera-routing regression passed, flutter analyze clean. APK build/inspection recorded below; physical acceptance remains pending.
The offline script targets `lib/main_staging.dart` with the four local modes.
The separate banknote camera diagnostic uses `lib/main_banknote_evaluation.dart`.
For network variants see the [LAN](../online/lan-apk.md) and [HTTPS](../online/render-free-deployment.md) guides.

## Build

From repository root in PowerShell with prepared evaluation models and runtime:

```powershell
& ./tool/banknote/build_integrated_test.ps1 -JavaHome 'C:/Program Files/Java/jdk-21.0.11'
```

The script validates the pinned banknote model and shared runtime recipe and
builds all models together. Output `build/app/outputs/apk/release/seemate-banknote-internal.apk`.
Package `dev.example.flutteragenticstarter.banknoteinternal`, label
“SeeMate AI — Test”; it does not replace installed SeeMate or the `.banknotespike`
camera diagnostic. Permissions/preferences are separate and must be set again.
Normal builds retain the original package and label.

## Device checks (not yet recorded as passed)

1. Open the new Test app and dismiss/listen to guide. Grant camera only when
   requested. Deny/permanently deny/regrant camera and verify recovery.
2. Check all four actions: objects, target search, OCR and banknotes. Switch
   repeatedly; no old result or speech after leaving a mode. One camera only.
3. Banknotes: one note at a time, both faces, all nine denominations per
   [checklist](device-checklist.md). No counting or authenticity claim.
4. With the current UI, hold the note still. A repeat after two seconds needs
   fresh, stable frames. Tap the preview to pause speech. Say “Tiếp tục đọc” or
   reselect the mode to scan again. Check that “Nghe lại” rejects stale results.
5. Voice commands: nhận diện tiền, đọc mệnh giá, dừng đọc, tiếp tục đọc, nghe lại,
   quay lại. Test silence/out-of-list phrases and microphone denied. “Chụp” stays OCR-only.
6. Switch to Settings: spoken feedback toggle applies on return. Missing local
   voice shows accessible guidance and leaves touch/text controls usable.
7. Airplane mode, background/resume, rotation/text scaling/TalkBack. Record
   camera-to-speech latency, Stop latency and memory/heat after20minutes.

The runtime's synthetic silence once returned text. Runtime compatibility tests
cannot establish command accuracy or absence of false voice activations.

## Distribution boundaries

Only internal evaluation authorized. Model MIT card vs embedded AGPL and
ORT1.28.2 notices provenance remain unresolved for release. The shared runtime
recipe uses exact per-ABI core hashes, not pickFirst. Do not publish this APK or
claim full model/target-user acceptance from passing automatic tests.

## Build result — 2026-11-30

`assembleRelease` and lintVitalRelease passed (no skipped lint task). Output
seemate-banknote-internal.apk,267923533bytes, SHA256
`b4f7baa5f7c425d2f78081b5d900bfad07e1049cfbd29f15368646971c52f8f2`.
Signature v2 verifies. Manifest package/label match above; INTERNET absent.
Audited best.onnx, EfficientDet and Zipformer assets verified. Supported packaged
ABIs arm64-v8a,armeabi-v7a,x86_64 each have one shared core plus Java/Sherpa JNI.
Core stripping by Gradle changes file hashes; final ZIP copies match stripped
intermediates. This APK was not installed/tested physically in this integration
run: user chose to test it themselves. Earlier camera/runtime trials were
separate builds and do not establish I08 acceptance for this APK.
