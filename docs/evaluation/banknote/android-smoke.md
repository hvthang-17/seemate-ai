# Android ONNX spike — 2026-11-30

Status: runtime smoke on Realme5i succeeded; real-banknote quality is not evaluated.
Device RMX2032, Android10. ONNX Runtime Android1.32.0 CPU,2 intra-op threads,
1 inter-op thread, exact model hash and mapping in [artifact audit](README.md).

The first device run loaded `best.onnx` and returned finite `[1,13,8400]` output
for black synthetic input `[1,3,640,640]`. First inference624.084531ms.
This is one cold sample, not camera-to-speech latency, FPS or a quality benchmark.
No camera frame, real note image, OCR content or recorded speech was collected.

## Isolation and build

The optional Gradle property selects src/localBanknote and the official ORT SDK;
normal builds select src/noBanknote and return a typed missing-model error.
The evaluation application ID ends in `.banknotespike`, so device installation
does not replace the user's normal SeeMate app. Main UI has no banknote button.
The MethodChannel spike and its instrumentation are technical evaluation only.

```powershell
# From repository root; model prepared with tool/banknote/fetch_model.py.
$repo = (Get-Location).Path
$banknoteModel = (Resolve-Path .dart_tool/seemate-banknote/model).Path
$target = (Resolve-Path lib/main_staging.dart).Path
cd android
.\gradlew.bat :app:assembleRelease :app:assembleReleaseAndroidTest `
  "-PseemateBanknoteModelDir=$banknoteModel" "-Ptarget=$target"
cd $repo

# Use your Android SDK adb executable and an authorized device.
adb install -r build/app/outputs/apk/release/app-release.apk
adb install -r build/app/outputs/apk/androidTest/release/app-release-androidTest.apk
adb shell am instrument -w dev.example.flutteragenticstarter.banknotespike.test/dev.example.flutteragenticstarter.BanknoteSmokeInstrumentation
```

Use the JDK configured for this repository. Model weights remain in ignored
local storage; packaging for internal evaluation does not resolve distribution
licensing. `lintVitalRelease` ran during this build, not bypassed.

Native glue uses the official ORT SDK rather than a custom inference engine.
The small platform adapter is needed for the existing camera's strided YUV planes,
rotation/letterbox and the exact raw YOLO tensor. This is the package-first
exception for preprocessing/channel glue; image-space parity still needs test.

## Remaining integration gates

- Model card MIT versus embedded AGPL-3.0: user accepts considering AGPL,
  final redistribution terms remain unresolved.
- Sherpa-ONNX2.0.1 AAR also bundles libonnxruntime.so. Combined flags are rejected
  until a common runtime's ABI and both paths are tested; no blind pickFirst.
- No camera image parity, real-note coverage, precision/recall, TalkBack or
  user-task validation. G1 quality gate remains unpassed.

## Repeated device probe

On2026-11-30 the updated instrumentation passed strided neutral YUV4x2,
letterbox-to8x8 and rotation0/90/180/270 checks. A black input is uniform;
these tests verify geometry/padding/strides, not real-image color/orientation parity.
Same RMX2032: cold531.088125ms,2warmups,10measured CPU inferences;
median464.302864ms,min457.246771ms,max475.414635ms,p95(nearest-rank)475.414635ms.
All tensors finite. This tiny synthetic benchmark excludes camera conversion,
stability waiting and speech, and is not a reliable sustained-session p95.
The proposed3–5fps pilot rate is not established; inference alone is about2fps.
Default(no banknote) compileReleaseKotlin also passed after evaluation build.

## Shared runtime and camera evaluation — 2026-11-30

Internal diagnostic sharedORT1.28.2 + pinnedSherpa2.0.1 passed on RMX2032:
banknote preprocessing/inference, Zipformer1s synthetic silence decode, then
banknote inference again. Cold526.578333ms;2warmups,10measured,median495.3254685ms,
p95nearest-rank508.969271ms. No real banknote accuracy or real command test.
Silence produced nonempty text; the initial test requiring empty text failed.
The runtime test now reports this boolean rather than equating silence text
with a native ABI failure. This remains a real ASR false-activation risk to test.

Isolated camera evaluation APK installed on the user's device, entrypoint
main_banknote_evaluation.dart. User must explicitly tap Start. No main product
routes changed. Model/license notices provenance remains unresolved for release.
APK SHA8050b00c37d800ac5883cf4cd32a750fd6d5f4f6a4a32f3bda65e7179b90fb40.
Flutter138tests pass, analyze clean. Native shared build/lintVitalRelease pass.

## User camera confirmation — 2026-11-30

The user reported that banknotes are recognized in the installed evaluation app.
This confirms a successful real-camera recognition trial, not a completed
nine-denomination/two-side evaluation. Denominations, sides, number of trials,
network state, speech correctness, image conditions and exact APK checksum for
this user trial were not supplied. Do not infer precision/recall, latency or
full G1 acceptance from this confirmation. Continue the device checklist.
