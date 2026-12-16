# PRD: SeeMate AI

This document is the source of truth for detailed product requirements, user
stories, acceptance criteria, and success metrics. The
[PDR](../docs/project-overview-pdr.md) owns the product overview and MVP scope;
keep its summaries aligned with this PRD when requirements change. Resolve
conflicts explicitly before implementing affected behavior.

As of 2026-12-16, the Android app integrates object recognition and search,
OCR, speech and local preferences. Banknote recognition and optional online
object analysis are extensions described below. Available features depend on
the models, runtime libraries and backend configuration packaged with each build.
The checklists specify acceptance criteria. See the [codebase summary](../docs/codebase-summary.md#implementation-status)
for implementation status and section 9.6 for remaining validation work.

## 1. Introduction / Overview

SeeMate AI is an Android application that helps blind people and people with low vision perceive nearby objects and printed text through a phone camera and spoken feedback. It reduces dependence on another person for common tasks such as finding a water bottle, reading a product label, or understanding where a detected object appears in the camera view.

The MVP combines three AI-assisted flows in one accessible app: object detection, text reading (OCR), and relative-position guidance. Core recognition is designed to run on-device after required models and language data are present. The product is an assistive tool only; it does not replace a white cane, guide dog, or professional mobility aid.

## 2. Goals

- Let a Vietnamese-speaking user start an object-search, object-recognition, or text-reading task with a voice command or accessible touch control.
- Detect supported object classes on-device and announce a qualifying object's name and relative horizontal position: left, center, or right.
- Extract visible Vietnamese text from the camera on request and read the extracted text aloud.
- Keep the core object-detection and OCR flows usable without an Internet connection after required on-device resources are installed.
- Give actionable spoken guidance instead of asserting a low-confidence result.
- Validate the three core flows with target users or an equivalent accessibility test protocol before MVP acceptance.

## 3. User Stories

### US-001: Start an accessible assistance mode
**Description:** As a blind or low-vision user, I want to select a recognition mode with speech or an accessible control so that I can use the app without relying on precise visual touch targets.

**Acceptance Criteria:**
- [ ] The assistance screen exposes Object recognition, Find an object and Read text with Vietnamese accessibility labels. The microphone area provides Stop reading by touch and as a TalkBack action.
- [ ] The app accepts the Vietnamese commands “Nhận diện đồ vật”, “Tìm [tên đồ vật]”, “Đọc văn bản”, “Dừng đọc”, “Chụp”, and “Quay lại”, or announces that it could not understand the command.
- [ ] “Chụp” captures one frame for OCR in Read text mode. Outside that mode, the app asks the user to open Read text first.
- [ ] On the assistance screen, “Quay lại” returns to the idle mode chooser, cancels current work and closes the camera. In Settings, it closes Settings.
- [ ] Every action has a touch alternative when speech recognition is unavailable.
- [ ] Voice input uses user-initiated short command sessions; unavailable offline recognition never triggers an automatic cloud fallback.
- [ ] Controls are reachable with Android TalkBack and have a minimum 48 x 48 dp touch target.
- [ ] `flutter analyze` and relevant widget tests pass.
- [ ] Verify on a physical Android device with TalkBack. Emulator checks supplement device tests.

### US-002: Recognize nearby objects
**Description:** As a user, I want the app to identify supported objects in the camera view so that I can understand what is in front of me.

**Acceptance Criteria:**
- [ ] The app requests camera permission before starting a camera session and gives an accessible explanation if permission is denied.
- [ ] A captured frame is processed by the bundled on-device object-detection model without sending the frame to an application server.
- [ ] For each retained detection, the result includes a supported label and confidence score.
- [ ] The app speaks a result only when it meets the configured confidence threshold.
- [ ] When no detection qualifies, the app says that it cannot identify the object and suggests improving lighting, focus, or camera angle.
- [ ] `flutter analyze` and automated detection-result mapping tests pass.

### US-003: Find a requested object
**Description:** As a user, I want to ask for a specific supported object so that I can locate it more independently.

**Acceptance Criteria:**
- [ ] A command such as “Tìm chai nước” starts a search for the mapped supported object label.
- [ ] While the target is absent, the app does not announce unrelated detections as a successful match.
- [ ] When the target qualifies, the app announces its name and relative position.
- [ ] A target outside the local catalog must never start a misleading local search. Explain unavailability in Vietnamese or use the consent and network checks for the optional online search described below.
- [ ] Repeated matching results within the configured suppression interval are not read again.
- [ ] `flutter analyze` and unit tests for target matching and duplicate suppression pass.

### US-004: Announce relative object position
**Description:** As a user, I want to hear whether a detected object is on the left, center, or right so that I can adjust the camera direction.

**Acceptance Criteria:**
- [ ] The app derives position from the horizontal center of the detected bounding box relative to the camera frame.
- [ ] The frame is partitioned into exactly three configurable horizontal zones: left, center, and right.
- [ ] A qualifying result produces a Vietnamese message such as “Chai nước ở bên trái”.
- [ ] The UI and spoken guidance describe position as relative to the camera frame, not as distance or navigational safety information.
- [ ] Boundary-zone mapping is covered by automated tests.

### US-005: Read printed Vietnamese text
**Description:** As a user, I want the app to extract and read visible text so that I can access labels and documents.

**Acceptance Criteria:**
- [ ] “Đọc văn bản” opens the preview. The capture button or “Chụp” sends one frame to the bundled Google ML Kit Text Recognition v2 Latin-script model on the device.
- [ ] The app displays the extracted text in a readable, selectable result area and passes it to Android Text-to-Speech in Vietnamese.
- [ ] “Dừng đọc” immediately stops active Text-to-Speech playback.
- [ ] The microphone touch area remains reachable during playback as the pause control; voice-stop behavior is checked with TTS and TalkBack active.
- [ ] Empty or unusable OCR output produces a spoken suggestion to improve lighting, focus, framing, or distance.
- [ ] The app does not claim verbatim accuracy when OCR confidence or quality is insufficient.
- [ ] `flutter analyze` and OCR-state/widget tests pass.
- [ ] Verify capture, Vietnamese output and speech interruption on a physical Android device.

### US-006: Operate core functions offline
**Description:** As a user, I want the essential features to work without Internet so that I can use the app in more situations and keep camera content private.

**Acceptance Criteria:**
- [ ] With airplane mode enabled and required model/language resources already installed, object detection completes locally.
- [ ] With airplane mode enabled and the required ML Kit package installed, OCR completes locally.
- [ ] The app shows a clear local-resource setup state when a required model or Vietnamese TTS voice is unavailable.
- [ ] Object-detection and OCR models are bundled with the app; Vietnamese TTS uses an installed voice that does not require a network connection.
- [ ] Speech-to-Text offline support is detected or documented as device-dependent; touch controls remain usable if it is unavailable.
- [ ] No image frame is uploaded by a core recognition flow. Only a separate, user-initiated online request with consent may send a fresh JPEG.
- [ ] Offline verification steps are documented and executed on physical Android devices using the matrix in section 9.6; emulator checks are supplementary.

### US-007: Persist user preferences locally
**Description:** As a user, I want my accessibility preferences retained on my phone so that I do not need to configure the app each time.

**Acceptance Criteria:**
- [ ] The app persists at least speech rate, spoken-feedback enabled state, and duplicate-announcement suppression setting locally.
- [ ] Settings are restored on the next application launch without requiring an account.
- [ ] The MVP does not send settings or recognition history to a remote service.
- [ ] `flutter analyze` and persistence tests pass.

## 4. Functional Requirements

1. **FR-1:** The system must run on Android and provide a Vietnamese-first accessible interface.
2. **FR-2:** The system must obtain camera frames only after Android camera permission is granted.
3. **FR-3:** The system must support object recognition, target search, OCR reading and the Stop reading action through both accessible touch controls and the defined Vietnamese voice commands.
4. **FR-4:** Local object detection must use an on-device TensorFlow Lite/LiteRT model and only report supported labels mapped to the v1 classes in section 9.2.
5. **FR-5:** The system must filter detections by a configurable confidence threshold before visual or spoken reporting.
6. **FR-6:** The system must classify a reported detection as left, center, or right from its bounding-box center; it must not expose this value as a distance measurement.
7. **FR-7:** In target-search mode, the system must announce success only for a detection mapped to the requested target.
8. **FR-8:** The system must suppress repeated spoken announcements of the same qualifying result over consecutive frames for a configurable interval.
9. **FR-9:** OCR must use Google ML Kit Text Recognition configured for on-device use and read extracted Vietnamese text through Text-to-Speech.
10. **FR-10:** The system must stop Text-to-Speech immediately on a Stop reading command or control.
11. **FR-11:** When recognition quality is inadequate, the system must provide a non-assertive Vietnamese corrective prompt rather than a confident label.
12. **FR-12:** The system must retain supported settings locally using SharedPreferences and/or SQLite/Drift; no account is required for MVP.
13. **FR-13:** The core object-detection and OCR flows must not require an Internet connection after their required on-device resources are installed.
14. **FR-14:** The system must continue to offer touch controls when device speech recognition cannot operate offline.
15. **FR-15:** The app must clearly state in onboarding and relevant result screens that it is not a mobility-navigation or obstacle-avoidance system.
16. **FR-16:** Voice-command sessions must be user-initiated and prefer on-device recognition; the app must not automatically fall back to cloud recognition when offline support is unavailable.
17. **FR-17:** The MVP configuration must disable Firebase Analytics, PostHog, Crashlytics, Remote Config, and Messaging, and must not log camera frames, extracted OCR content, or recorded speech.

## 5. Non-Goals (Out of Scope)

- Measuring exact distance, depth, object size, or safe walking paths.
- Replacing white canes, guide dogs, orientation-and-mobility training, or dedicated safety equipment.
- Guaranteeing detection of every object, obstacle, or Vietnamese text under all lighting and camera conditions.
- Cloud image processing outside the [online object analysis and search exception](tasks-online-object-detection.md#12-hợp-đồng-tích-hợp-on01), image storage, user accounts, cross-device sync or recognition-history synchronization.
- A guarantee that Speech-to-Text works offline on every Android device.
- iOS, web, desktop, or wearable releases in the MVP.
- Identifying people, faces, emotions, currency authenticity, medical information, or hazardous objects as safety-critical decisions.
- Recognizing or searching for Wallet, Keys and Bread with the local v1 detector.

## 6. Design Considerations

- Design for non-visual operation first: TalkBack labels, clear focus order, large touch targets, concise Vietnamese spoken prompts, and an unambiguous microphone touch-to-pause control.
- Avoid continuous or overly frequent speech. Announcements must be interruptible and duplicate suppression must be configurable.
- Show the camera preview and textual result for low-vision users and testers, but do not require visual interpretation to complete a core flow.
- Communicate uncertainty plainly: for example, “Không nhận diện rõ. Hãy đưa camera gần hơn hoặc tăng ánh sáng.”
- Do not use color alone to convey state. Respect Android text scaling and system accessibility settings.

## 7. Technical Considerations

- Target stack: Flutter with Dart 3 and Riverpod 2 for state management.
- Use a platform camera integration, TensorFlow Lite/LiteRT for object detection, Google ML Kit Text Recognition for OCR, Speech-to-Text for commands, and Text-to-Speech for feedback.
- Run inference asynchronously and throttle camera-frame processing so the UI remains responsive and spoken output stays intelligible.
- The supported object-label list, confidence threshold, position-zone boundaries, and duplicate-suppression interval must be represented as configurable application settings, not scattered magic values.
- Store preferences locally using SharedPreferences; use SQLite/Drift only if a defined local history or structured data feature requires it.
- Verify Android runtime permissions, behavior in airplane mode, and availability of Vietnamese offline TTS/STT resources on the selected test device.
- The product must not log, persist, or transmit raw camera frames in MVP diagnostics.
- Bundle detection and OCR models, use an installed offline Vietnamese TTS voice, and validate speech-recognition availability per device. Section 9.6 records the selected directions, rationale, and evidence still required.

## 8. Success Metrics

- On a target Android device in airplane mode with resources preinstalled, object detection and OCR complete without a network request in 100% of the defined acceptance test runs.
- In controlled representative test scenes, the app gives a correct left/center/right zone for qualifying detections in at least 90% of recorded trials.
- At least 80% of target-user or accessibility-proxy testers can complete each core flow—find a supported object, read a short text, and stop speech—without assistance after onboarding.
- The app announces no duplicate match more than once during the configured suppression interval in automated and manual test scenarios.
- No P0/P1 accessibility defect remains open at MVP release review.

Section 9.6 adds provisional detection/OCR quality and performance targets.
Confirm their feasibility in a pilot before adopting them as final acceptance
thresholds; no benchmark results have been recorded yet.
The existing section 8 targets are specified requirements awaiting validation,
not measured achievements. Use the [evaluation protocol](../docs/evaluation-protocol.md)
for scoring, scenes, devices, user testing, and evidence status.

## 9. Decisions, Assumptions, and Validation Plan

### 9.1. Supported Device Matrix

The proposed MVP target is Android API 29 or later (Android 10+), on ARM64 devices with at least 4 GB RAM and an autofocus-capable camera. The device must also have sufficient free storage for the application and its required AI models and language resources.

Representative testing should include Samsung, Xiaomi, OPPO, and other common Android devices. This is a target configuration, not a compatibility guarantee. The team must validate it on representative physical devices before making a support commitment.

### 9.2. Object Classes and Vietnamese Phrase Mapping

On 2026-11-10, the v1 recognition and search scope was set to the 16 classes
below. The model used for v1 acceptance must cover all 16. Class coverage and
quality for the integrated build remain pending on physical Android devices.

| Group | Object classes |
| --- | --- |
| Personal items | Phone, Backpack |
| Drinks | Bottle, Cup |
| Food | Apple, Banana |
| Household items | Chair, Table (dining table), Book, Remote |
| Electronics | Laptop, Keyboard, Mouse |
| Other items | Clock, Scissors, Umbrella |

The [command parser](../lib/shared/assistance_contracts/voice_command_contract.dart)
maps Vietnamese target phrases to application object keys.

| Vietnamese command | Application object key |
| --- | --- |
| Tìm chai nước | Bottle |
| Tìm điện thoại | Phone |
| Tìm quyển sách | Book |
| Tìm cái ghế | Chair |

The [v1 catalog](../lib/features/object_detection/domain/v1_detection_catalog.dart)
maps model label strings to these keys and supplies the 16 choices in the local
picker. Wallet, Keys and Bread remain unsupported by the local detector.
The [search router](../lib/features/assistance/domain/object_search_route.dart)
requests a name for “Tìm vật”, uses local search for catalog matches and routes
other names such as “chìa khóa” to the optional online handler. The same routing
applies to typed names in configured builds. Voice commands use a defined
vocabulary with an open search target.

### 9.3. Confidence Threshold and Duplicate Suppression

The initial pilot proposed three consecutive frames for both modes. The
[current stability logic](../lib/features/object_detection/domain/detection_stability.dart)
uses different rules for recognition and search. Record the tested configuration
when benchmarking these defaults.

| Parameter | Object recognition | Target search |
| --- | --- | --- |
| Confidence threshold | 0.50 | 0.50 |
| Tracking | Same class and zone, bounding-box IoU ≥0.50 | Same class and zone, bounding-box IoU ≥0.50 |
| Stability | 2 observations within 3 processed frames | 3 consecutive processed frames |
| Duplicate suppression | Suppress an unchanged scene of object/zone pairs | Suppress the same object/zone pair for 2 seconds by default |
| Spatial zones | Left, Center, Right | Left, Center, Right |

For a bottle detected across ten consecutive frames, the app must not speak ten announcements. The [speech coordinator](../lib/features/speech/data/android_speech_coordinator.dart) checks the scene or target before speaking. Benchmark these parameters using representative scenes and usability feedback. Banknotes have a separate repeat policy.

### 9.4. Local Recognition History

Recognition history is out of scope for MVP. The app stores first-use guide status and [local preferences](../lib/features/settings/data/local_assistance_preferences_repository.dart) including appearance, speech rate, spoken feedback, duplicate suppression, detection thresholds and zone boundaries, online consent and Wi-Fi policy.

A future version may use SQLite/Drift for optional local history. If added, it must let the user delete individual records or all records, disable history, and understand the retention period. Raw camera images must not be saved by default.

### 9.5. User Testing and Validation

The team must conduct validation in three stages:

1. **Functional testing:** verify supported object classes, OCR output, voice-command recognition, Text-to-Speech, and offline operation.
2. **Usability testing:** where access is feasible and appropriate, invite blind or low-vision participants to find a bottle on a table, find a phone in the camera view, read a product label, and control the app with voice.
3. **Evaluation:** record task-completion rate, completion time, false recognitions, duplicate announcements, ease-of-use feedback, and satisfaction.

Participation must be voluntary and based on clear consent. The team must explain the testing purpose, protect personal data, and exclude tasks that require unsafe movement or navigation.

### 9.6. Open Decisions and Validation Gaps

The team began recording implementation decisions on 2026-11-08. This is
the central decision and validation register; other documents should link here.
Selection does not imply implementation, measured quality, or compatibility.
All items remain pending validation until supporting evidence is recorded or
linked here. Follow the [evaluation protocol](../docs/evaluation-protocol.md)
for frozen scene manifests, detection/OCR scoring, device/latency measurements,
user studies, and acceptance records. Its proposed sample counts and task limits
also require pilot confirmation. Package candidates require compatibility and maintenance checks
before a version is pinned. Synchronize affected requirements and PDR summaries
when a validated decision changes scope or acceptance criteria.

| Item | Selected direction | Rationale | Evidence still required |
| --- | --- | --- | --- |
| Object-detection model and class mapping | EfficientDet-Lite0 via MediaPipe Tasks Vision. The [Realme 5i baseline](../docs/evaluation/object_detection/v1-realme-5i-baseline.md) records a model checksum and sample observations | Establish the camera-to-speech pipeline on mobile hardware with the agreed v1 vocabulary | Verify the release artifact, provenance, license, checksum, label mapping and device results for all 16 classes |
| Dataset and evaluation scenes | Combine appropriately licensed data with labeled images collected in representative indoor environments | Evaluate everyday objects and conditions relevant to Vietnamese users | Source/license or consent records, annotations, split manifest, and locked evaluation scenes |
| Vietnamese OCR | [Android integration](../docs/evaluation/text_speech/n3-integrated-realme-5i.md) uses bundled ML Kit Latin `com.google.mlkit:text-recognition:16.0.1` through a [Flutter platform channel](../lib/features/text_reading/data/ml_kit_text_reader.dart), one frame per capture | Keep OCR available locally and avoid repeated speech from continuous processing | Vietnamese ground-truth results and documented offline runs on the selected devices |
| Vietnamese voice resources | Installed offline `vi-VN` TTS voice, user-initiated short STT commands, and Zipformer Vietnamese 30M int8 via Sherpa-ONNX in the [Android evaluation build](../docs/evaluation/text_speech/n3-03-voice-commands.md). No automatic cloud fallback. | Provide a local recognizer for the Android 10 test device while preserving accessible touch controls | Per-device voice/resource availability, command accuracy, TTS/TalkBack coexistence, stop behavior, and model licensing before release |
| Benchmark devices | Three physical device profiles defined below, prioritizing available phones | Cover minimum hardware and manufacturer differences without requiring new purchases | Named devices, Android/RAM/engine versions, resource setup, and benchmark reports |
| Quality and performance acceptance | Provisional targets and measurement rules below; retain section 9.3 values for the pilot | Measure recognition quality separately from position accuracy and end-to-end responsiveness | Pilot feasibility, fixed protocol and thresholds, per-class results, and latency/resource measurements |
| User/accessibility evaluation | Pilot with 5–8 target users, fix issues, then run a confirmation round | Find usability failures early and assess each core task | Participant counts, protocol, consent, per-task outcomes, and open-defect report |
| Telemetry and network scope | Disable Firebase Analytics, PostHog, Crashlytics, Remote Config, and Messaging in MVP; minimal local technical logs only | Reduce unnecessary network services and simplify privacy/offline verification | Configuration audit and airplane-mode/network-traffic checks; no images, OCR content, or speech in logs |

#### Model coverage and dataset protocol

EfficientDet-Lite0 pretrained on COCO is the integration baseline and a v1
candidate. Map Phone to `cell phone` and limit Table to `dining table` in v1.
Verify the mappings and per-class quality for all 16 required classes before
acceptance. Fine-tune or replace the baseline if it misses the agreed v1
coverage or quality criteria. Wallet, Keys, and Bread require model and data
work for a later scope because the COCO label set lacks those classes.

Start the data pilot with approximately 200–300 labeled images per class that
needs additional training, then expand according to observed errors. This is
an initial collection budget, not evidence of sufficient training data. Include
different physical examples, angles, lighting, clutter, and occlusion.
Split training, validation, and test data by physical object, room, or capture
session; do not scatter adjacent frames from the same video across splits.
Lock the test set before tuning confidence and duplicate suppression.

#### Physical-device matrix

| Profile | Target coverage |
| --- | --- |
| Minimum-level phone | ARM64, 4 GB RAM, Android 10/11 where available |
| Primary development phone | Android 12 or later, representative mainstream hardware |
| Manufacturer-variation phone | A different manufacturer; prioritize Samsung, Xiaomi, or OPPO across the matrix |

Record exact phone model, Android version, RAM, STT/TTS engine, installed
language resources, and model/package versions. If a profile is unavailable,
record the coverage gap rather than claiming validation. Use physical phones
for camera/AI performance; emulator results supplement functional checks.

On-device STT support and Vietnamese availability must be checked independently
of TTS availability. Test Android 10/11 and Android 12+ separately where
available. Select an installed `vi-VN` TTS voice that reports no network
requirement. Provide accessible resource-setup guidance when unavailable;
touch/TalkBack controls remain usable when STT is unavailable. Verify voice
stop while TTS is speaking and TalkBack is active, and keep the touch stop
control reachable with priority handling.

#### Provisional quality and performance targets

These are pilot targets, not benchmark results or finalized release gates.
Retain section 8's existing acceptance targets. Document and agree any changes
to these provisional thresholds after the pilot and before final evaluation.

| Measure | Initial target | Measurement rule |
| --- | --- | --- |
| Detection | Precision ≥90%, recall ≥80% at IoU ≥0.5 | Match predictions to labeled boxes on the locked test set; report each class and aggregate results at the configured confidence threshold |
| Relative position | ≥90% correct left/center/right | Evaluate qualifying detections separately; also report full object-search task success |
| Vietnamese OCR | Character error rate (CER) ≤10% on clear printed text | Compare with human-transcribed ground truth; normalize Unicode/whitespace consistently while preserving Vietnamese diacritics; report labels and paragraphs separately |
| Stable detection feedback | P95 ≤2 seconds | From the first evaluable frame containing the target to the start of correct spoken feedback, including frame processing, stability checks, and audio scheduling |
| Short-text OCR | P95 ≤3 seconds | From Read text to the displayed result. Record capture-to-result latency separately to distinguish processing time from framing time. Define text length and capture conditions before benchmarking |
| Touch stop | P95 ≤300 ms | From touch activation to cessation of TTS playback |
| Continuous session | 15 minutes without crash | Record peak RAM, temperature, and throughput degradation on each test phone; use results to set resource budgets |

P95 is the latency below which 95% of measured trials fall. Record sample
counts, cold/warm start conditions, and device configuration. Evaluate difficult
OCR conditions separately from the clear-print target. A confidence threshold
of 0.50 is not a claim of 50% accuracy. Tune the mode-specific stability
and suppression rules in section 9.3 on validation data, then freeze the
configuration for final evaluation.

#### User evaluation and network verification

Use a 5–8-person pilot with target users to find issues, then fix defects before
the confirmation round. Record the confirmation sample size before evaluation.
For each task in section 9.5, report absolute completions and percentages,
completion time, assistance required, and errors. Report accessibility-proxy
results separately from blind/low-vision participant results. An 80% completion
rate from five participants means four completions and must not be presented
as broad population-level evidence.

Bundle detection and OCR models with the app; disclose any one-time setup of
Vietnamese speech resources before offline use. Validate recognition in airplane
mode and inspect network traffic with connectivity enabled. Verify that the
disabled SDKs and local recognition flows do not initiate unexpected network requests
or transmit camera, OCR, or speech content. Test uploads for the opt-in online
extension separately under the [online policy](tasks-online-object-detection.md#12-hợp-đồng-tích-hợp-on01). Any later service activation needs
a recorded purpose and permitted data scope.

#### Technical references

- [Google AI Edge: Object Detector and EfficientDet-Lite0](https://developers.google.com/edge/mediapipe/solutions/vision/object_detector)
- [TensorFlow COCO label map](https://github.com/tensorflow/models/blob/master/research/object_detection/data/mscoco_label_map.pbtxt)
- [ML Kit supported languages](https://developers.google.com/ml-kit/vision/text-recognition/v2/languages)
- [ML Kit Android text recognition: bundled and unbundled models](https://developers.google.com/ml-kit/vision/text-recognition/v2/android)
- [SeeMate Android dependencies and model source sets](../android/app/build.gradle)
- [Sherpa-ONNX offline Zipformer models](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/offline-transducer/zipformer-transducer-models.html)
- [Android TTS Voice network requirement](https://developer.android.com/reference/android/speech/tts/Voice)

## Vietnamese banknote recognition

The [integrated internal build](../docs/evaluation/banknote/integrated-test.md)
uses YOLO26 Vietnamese Money (`best.onnx`) with ONNX Runtime. The fourth
on-device action shares the camera, speech coordinator and voice commands.
It scans one note at a time across nine denominations from 1,000 to 500,000 VND.
Repeating the same denomination after about two seconds requires fresh stable
observations. Counting notes, totaling values and authenticating currency remain
out of scope. Both sides of every denomination, negative scenes and distribution
licenses still need review. See the [feature requirements](prd-vietnamese-banknote-recognition.md)
and [model audit](../docs/evaluation/banknote/README.md).

## Unified assistance screen and voice commands

The microphone covers the preview. A tap interrupts speech and pauses automatic
feedback without requesting microphone permission. Hold until the readiness
vibration, speak and release to finish. TalkBack users activate the microphone
once to start a session and again to finish it. Stop reading is in the action menu.
In OCR mode, “Tiếp tục đọc” restarts the captured text from the beginning.
The banknote panel omits dedicated replay and resume buttons. See the
[UX/UI tasks](tasks-seemate-ux-improvements.md) for acceptance and device checks.

## Yêu cầu phân tích đồ vật online — 06/12/2026

“Nhận diện đồ vật” luôn chạy trên máy. Bản có cấu hình backend hỗ trợ “Phân tích online” và tự chọn cách xử lý “Tìm [tên vật]” theo danh mục 16 lớp. Ứng dụng không nhận các lệnh “Phân tích offline”, “Phân tích lại” hoặc “Tìm bằng online”. Đã thử LAN trên Android và xác minh proxy HTTPS Oregon với ảnh mẫu. Cần thử APK trên Wi-Fi khác và dữ liệu di động theo [kế hoạch online](tasks-online-object-detection.md).

Online mặc định tắt và “Chỉ Wi-Fi” mặc định bật. Khi người dùng vừa đồng ý qua hộp thoại, [ứng dụng lưu lựa chọn và yêu cầu thao tác lại](../lib/features/assistance/presentation/online_assistance_actions.dart). Mỗi yêu cầu được phép gửi một JPEG mới và tên mục tiêu nếu có, qua backend tới Gemini. Trong chế độ online, chủ động chọn “Tiếp tục đọc” khi còn yêu cầu trước sẽ tạo yêu cầu mới với ảnh mới. Không lưu ảnh, ghi log nội dung, dùng cache hoặc hàng đợi gửi lại. OCR, tiền, STT, khung hình nền và telemetry nằm ngoài ngoại lệ. Xem [hợp đồng ON01](tasks-online-object-detection.md#12-hợp-đồng-tích-hợp-on01).
