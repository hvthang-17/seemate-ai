# Banknote ONNX and Zipformer: runtime compatibility audit

Date: 2026-11-30. Read-only artifact inspection; no combined Android runtime
smoke test was performed by this audit. This report does not establish model
accuracy or change the model licensing gate.

## Why the initial combination is unsafe

Inspected local `sherpa-onnx-2.0.1.aar` and official Maven
`com.microsoft.onnxruntime:onnxruntime-android:1.32.0`. Both package a
`jni/<abi>/libonnxruntime.so` with the same SONAME but different bytes/versioned
exports. NDK28.2.13676358 `llvm-readelf --dyn-syms`, `--version-info` and `-d`
show the following for arm64-v8a:

| Component | Concrete dependency/export |
| --- | --- |
| Sherpa JNI and C API | DT_NEEDED `libonnxruntime.so`; undefined `OrtGetApiBase@VERS_1.28.2` |
| Sherpa bundled ORT core | Version `1.28.2`, exports `VERS_1.28.2` |
| Official ORT1.32 Java JNI | Requires `OrtGetApiBase@VERS_1.32.0` |
| Official ORT1.32 core | Exports `VERS_1.32.0`, not `VERS_1.28.2` |

Arm64 core hashes:

- Sherpa: `33847ad43bffe204699fd4a27f7f3603452a8cdaf2f9a44983a0bc31ffcf2da1`
- Official1.32: `cdb41e8b7d0e3cb5e000c705e9904979c3b11de6e4614d2e4398e04ae8dcb1bb`

A blind Gradle `pickFirst` cannot solve this: choosing either core leaves the
other consumer's ELF version requirement unmatched. C API table compatibility
would not bypass dynamic-loader symbol versioning. Merely requesting an older
C API from newer headers does not repair an already-linked JNI binary.

## Exact matching SDK exists

The [Sherpa v2.0.1 Android CMake source](https://github.com/k2-fsa/sherpa-onnx/blob/v2.0.1/cmake/onnxruntime-android-aarch64.cmake)
pins this package:

- [onnxruntime-android-1.28.2.zip](https://github.com/csukuangfj/onnxruntime-libs/releases/download/v1.28.2/onnxruntime-android-1.28.2.zip)
- Archive SHA256: `01518867f78241138b6aa25925802e843a4fa9085af8d303d49e35bbb52aff4d`
- Downloaded archive size:33,765,715 bytes; hash matched CMake source.
- ZIP contains AAR layout: `classes.jar`, Android manifest, JNI core and Java
  bridge for all four ABIs, C/C++ headers and metadata. It is not merely C headers.
- Header declares `ORT_API_VERSION 26`.
- Its arm64 Java bridge requires `OrtGetApiBase@VERS_1.28.2`.
- `javap` confirms `OrtEnvironment`/`OrtSession` Java inference APIs needed by
  the spike; compile against these matching classes, not official1.32 classes.

Core SHA256 comparison with Sherpa2.0.1 returned **byte-identical for all ABIs**:

| ABI | Shared core SHA256 |
| --- | --- |
| arm64-v8a | `33847ad43bffe204699fd4a27f7f3603452a8cdaf2f9a44983a0bc31ffcf2da1` |
| armeabi-v7a | `7a8f17a707e52e0ac3a026be319272876d9eae61f4bb19585292772d785f7744` |
| x86 | `fcb6cd80415f7951e58fdd8158a238946dce3710d5fee492b67174d5131f9eee` |
| x86_64 | `087e84297cad64acb823c3d901d6e0cc934e91add7cdb20da802cd1c0bea5c3e` |

Maven's [published version list](https://repo.maven.apache.org/maven2/com/microsoft/onnxruntime/onnxruntime-android/maven-metadata.xml)
has1.28.0 but no1.28.2; requesting an official1.28.2 AAR returned404. Do not
substitute1.28.0 based solely on its similar version string.

## Concrete next implementation options

**Preferred candidate:** use the exact matched1.28.2 SDK Java classes and Java
JNI, retaining Sherpa's already-matching core. Prepare a deterministic local
Java/JNI-only AAR by removing only duplicate `jni/*/libonnxruntime.so` entries
from the verified SDK archive. Verify each removed entry against the supplied
Sherpa core hash; fail closed on any mismatch. Preserve original notices and
record both input/output hashes and transform recipe. Do not package official
ORT1.32 or its Java bridge in the same APK. This avoids changing Sherpa's core
and is supported by concrete artifact matching; behavior still needs testing.

Alternative: rebuild Sherpa JNI/C API against one selected official ORT SDK and
ship matching official Java classes/JNI/core. This requires reproducible
Sherpa source/toolchain pinning and a full speech regression, not relinking the
existing Sherpa binary by renaming a file.

If neither path is implemented/tested, retain separate evaluation builds and
the fail-fast combined-build guard. No unsafe `pickFirst`, filename rename,
version-symbol patching or unverified core replacement.

## Required combined Android checks

1. Build/inspect APK: exactly one core per ABI, matching Java classes/JNI,
   expected versioned symbol providers and required model assets.
2. On a physical target: load banknote model and run black/gray/synthetic or
   approved non-personal fixture inference. Verify output shape and finite data.
3. Initialize the bundled Zipformer recognizer, decode synthetic silence and
   release it. This tests initialization, not real-command accuracy.
4. Reverse load order; alternate banknote/speech sessions, background/resume and
   repeated create/dispose. Check errors/crashes and memory growth.
5. Test actual Vietnamese commands separately and repeat banknote quality tests;
   successful silence inference does not validate either task's accuracy.
6. Measure latency/memory with combined packaging, and inspect all supported ABIs
   or narrow the declared evaluation ABI scope explicitly.

Audit extraction is under ignored `.dart_tool/seemate-banknote/runtime-audit/`.
No app/native source or dependency was changed by this read-only investigation.

## Internal implementation and device result

prepare_shared_runtime.py now verifies pinnedSDK/Sherpa hashes and all4core ABI
hashes, creates a derivative retaining SDK classes+JavaJNI while Sherpa supplies
its byte-identical core. Pass -PseemateSharedOrtAar=<derivedAAR> along with the
banknote/Zipformer/Sherpa properties. No officialORT1.32 SDK is packaged together.
The derivative manifest explicitly records unmatched1.32 wheel notice snapshots:
this is for internal diagnostics, NOT resolved1.28.2 redistribution provenance.

Combined synthetic Android smoke passed on RMX2032, Android10:
banknote -> Zipformer silence decode -> banknote, with finite model outputs.
See [device evidence](android-smoke.md). Silence produced nonempty transcript,
reported only as a boolean; no real-command correctness is established.
Default no-banknote Kotlin compilation also passed after these changes.
A camera evaluation screen is installed separately for real-banknote checks.
Only arm64-v8a device execution tested; otherABIs hash-checked, not run.
