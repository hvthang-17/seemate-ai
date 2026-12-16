# Task cải tiến UX/UI và lệnh nói — SeeMate AI

Ngày cập nhật: 2026-11-30. Trạng thái: đã triển khai các thay đổi nguồn; đang kiểm chứng tích hợp.

Tài liệu này chỉ quản lý các thay đổi tăng dần trên ứng dụng hiện có, không
xây dựng lại ứng dụng. Yêu cầu sản phẩm nền vẫn thuộc [PRD](prd-seemate-ai.md).
Ưu tiên micro giữ–thả; mọi task dưới đây chỉ hoàn thành khi có bằng chứng kiểm chứng.

The original baseline and planned commands below describe the 2026-11-30
work. The delivery table and device-feedback revision record later changes.
For the current [command list](../README.md#các-lệnh-nói) and optional
[online analysis](tasks-online-object-detection.md), see the linked guides.

### Original baseline and incremental scope

Source review on 2026-11-30: this is an improvement backlog, not a replacement
application. Preserve the existing assistance screen, Riverpod notifiers, shared
camera session, speech coordinator, offline STT adapter, model integrations,
local preferences and tests. Extend these components with focused changes; do
not create parallel recognition pipelines, a second settings store or a new
navigation shell. Existing automated coverage remains a regression baseline;
source availability does not establish physical-device accessibility acceptance.

| Existing implementation | Improvement required |
| --- | --- |
| AssistanceScreen already hosts four modes, camera/result panels and settings access. | Reposition existing controls into the proposed stable layout; preserve mode handling and camera ownership. |
| VoiceCommandButton already starts/cancels a short session, handles permission/lifecycle and vibrates in onListening. VoiceCommandContract defaults to five seconds. | Add explicit finish-with-result distinct from cancel, hold/release and accessible toggle activation; retain existing ready feedback and lifecycle guards. |
| CommandResult.parse already normalizes text, maps recognition/OCR/banknote/stop/home phrases and parses supported target names. | Add missing aliases, settings/help intents and a prompted target flow; retain existing phrases and catalog validation. |
| stopReading already stops speech, pauses feedback and cancels relevant work; the screen already has a bottom stop button. | Reuse this path; add coherent Resume behavior/label and verify pause semantics across modes. |
| Tiếp tục đọc and Nghe lại already dispatch to banknote handlers with mode/freshness guards. | Preserve banknote behavior; define mode-appropriate resume/repeat for other modes without pretending OCR sentence continuation exists. |
| SettingsScreen already loads/saves preferences and applies speech rate; slider is 0.5–2.0 with 15 divisions (0.1 steps), default preference 1.0. | Reuse these values/store/application path for voice adjustments and accessible step buttons; handle save failures without falsely confirming persistence. |
| Quay lại / Về màn hình chính currently select idle mode. | Preserve this meaning on the assistance screen; add settings-specific back handling rather than globally replacing the command. |

The command table below is the target vocabulary, not an inventory of missing
features. Preserve existing aliases including Nhận diện, Ngừng đọc, Ngừng phát âm,
Chụp ảnh, Chụp và đọc văn bản and Về màn hình chính even where omitted for brevity.

### Target screen and interaction

- One assistance screen: camera in the middle, transparent outline microphone
  centered over the preview, short result below, four fixed-order actions
  (Nhận diện đồ vật, Tìm đồ vật, Đọc văn bản, Nhận diện tiền). Following device feedback, the microphone
  also pauses speech; the separate bottom Stop/Resume button is removed.
- The microphone has contrasting light/dark outlines and a large touch area;
  its overlay must not appear in frames sent to recognition models.
- Hold to prepare/listen, release to finish recording and process. Stop app TTS
  and suppress automatic speech while listening; vibrate only once capture is
  actually ready. Early release cancels pending startup without late recording.
- TalkBack uses activate-to-start / activate-to-finish instead of requiring a
  hold gesture. Accessible touch controls remain available without offline STT.
- Keep control locations stable within a layout; adapt camera height first for
  large text/small windows without shrinking essential action targets.

### Planned Vietnamese command vocabulary

| Intent | Primary command | Accepted alternatives | Expected action |
| --- | --- | --- | --- |
| Object recognition | Nhận diện đồ vật | Nhận diện; Đồ vật; Xem phía trước | Start continuous supported-object recognition. |
| Target search | Tìm + supported object name | Tìm cái + supported object name | Search for that supported target and announce relative position. |
| Ask for search target | Tìm đồ vật | Tìm; Tìm vật | Ask for a target; user holds the mic again to answer. Do not automatically start recording. |
| OCR mode | Đọc chữ | Đọc; Đọc văn bản | Enter OCR mode and give a short capture instruction. |
| OCR capture | Chụp | Chụp văn bản | Capture/read once in OCR mode; otherwise ask the user to select Đọc chữ first. |
| Banknote recognition | Nhận diện tiền | Tiền; Đọc tiền; Đọc mệnh giá | Scan one banknote continuously; announce stable denomination without repeated speech. |
| Stop reading | Dừng đọc | Dừng; Im lặng | Stop current TTS and suppress further automatic speech until resumed. |
| Resume reading | Tiếp tục đọc | Tiếp tục; Đọc tiếp | Resume spoken feedback using current valid results; resuming OCR at an interrupted sentence is outside this task. |
| Repeat | Nghe lại | Đọc lại; Nhắc lại | Repeat a still-valid result; request a fresh scan if expired. |
| Help | Hướng dẫn | Tôi có thể nói gì | Speak a short list of commands appropriate to the current mode. |
| Open settings | Cài đặt | Cài đặt tốc độ đọc | Open settings and announce current speed plus available adjustment commands. |
| Increase speech rate | Đọc nhanh hơn | Nhanh hơn | Increase by one supported step and speak a sample at the new rate. |
| Decrease speech rate | Đọc chậm hơn | Chậm hơn | Decrease by one supported step and speak a sample at the new rate. |
| Reset speech rate | Tốc độ mặc định | — | Restore the existing application's default speech rate. |
| Query speech rate | Tốc độ hiện tại | — | Announce the current speed without changing it. |
| Light/dark appearance | Giao diện sáng; Giao diện tối; Đổi màu ứng dụng | Sáng; Tối; Đổi màu | Apply, announce and save the selected theme. |
| Online analysis | Phân tích online | Online | Request one new image when consent and network policy allow. |
| Contextual back | Quay lại | Về màn hình chính (existing home alias) | Quay lại closes settings when open; on the assistance screen retain existing return-to-idle behavior. Preserve the home alias behavior. |

Mode switching and speed commands are available from all four modes, without
an extra confirmation step. Normalize case, whitespace and ordinary punctuation
at the parsing boundary; do not use unrestricted fuzzy matching for actions.
Resolve complete command phrases before target-name parsing. Unknown commands
receive a short explanation. Targets outside the 16 local classes now use the
[online search policy](tasks-online-object-detection.md) on configured builds.

Rate adjustments reuse the existing persisted preference, default, bounds and
step when available. Audit and document their actual values before coding; do not
introduce an independent rate setting. At a boundary, announce “Đã ở tốc độ nhanh
nhất” / “Đã ở tốc độ chậm nhất” without changing the value. Save successful changes
and apply them across modes and restarts. Provide accessible Chậm hơn / Nhanh hơn /
Mặc định controls. A user-requested confirmation/sample may speak while automatic
feedback is paused; it must not silently enable automatic reading again.

### Implementation tasks and acceptance

- [x] **UX01 — Audit existing flows and command coverage.** Map each table row to
  parser, handler, settings preference and tests. Record current rate bounds,
  step/default and gaps; preserve existing supported commands and model limits.
- [ ] **UX02 — Priority: improve existing microphone.** Separate finish from cancel
  in the existing contract/adapter/button; extend existing state and retain ready
  vibration rather than rebuilding it. Test early
  release, quick tap, silence, canceled gestures, repeated presses, bounded session
  duration, permission loss, backgrounding and disposal. One gesture processes at
  most once; no recording survives cancellation or begins after early release.
  Include the TalkBack two-activation alternative in this task.
- [ ] **UX03 — Reorganize existing assistance screen.** Reuse its camera/result
  panels, four-mode menu and bottom stop control in the layout above with localized labels,
  stable focus and state across mode changes. Verify preview/overlay separation,
  text scaling, compact/landscape layouts and reachable microphone interruption.
- [ ] **UX04 — Extend existing mode/action commands.** Preserve current recognition,
  search, OCR and banknote handlers; implement only missing aliases, prompted target
  state and help. Test every alias, missing/unsupported targets, ambiguous
  text and mode guards. Stop the previous task before starting the next; reject
  stale asynchronous results. Spoken and touch actions share the same handlers.
- [ ] **UX05 — Complete existing reading control.** Reuse stopReading and banknote
  resume/repeat; extend missing cross-mode behavior with clear
  distinction between persistent automatic-speech pause and temporary microphone
  interruption. Verify immediate stop, duplicate suppression, result freshness and
  no app speech during capture; keep the previous pause state after commands.
- [ ] **UX06 — Extend existing settings with voice control.** Reuse SettingsScreen,
  persisted preferences and applySpeechPreferences; add missing settings/rate
  intents plus contextual Quay lại. Keep voice commands reachable while settings
  is open (the current button is on the assistance screen), using the same STT
  owner. Prevent settings' local draft from overwriting newer voice changes.
  Verify save failure, every step, both limits, default reset,
  query without mutation, sample at the selected rate, persistence after restart,
  cross-mode access, returning to the previous mode and equivalent touch controls.
  Opening settings suspends automatic announcements; microphone capture always
  ends before feedback/sample playback. Add parser and handler tests for aliases.
- [ ] **UX07 — Accessibility and delivery validation.** Run flutter analyze and
  flutter test, including semantic labels/state and large-text widget checks.
  Build a test APK; record physical Android results for hold/release, TalkBack,
  audio coordination, permissions, background/resume and airplane mode. Record
  target-user trials separately; unperformed checks remain explicitly unverified.

Source baseline and command/parser/adapter/settings test mapping are recorded above. Existing features must not be counted as new
implementation deliverables. Only gaps and changed behavior require new work.

Execution order: UX01 (reviewed) → UX02 → UX03 → UX04 → UX05 → UX06 → UX07.
User authorized implementation after reviewing this improvement backlog.


### Implementation evidence — 2026-11-30

- UX01: source audit recorded above; existing parser/adapter, assistance widgets,
  reading control and settings paths reused. New command coverage is exercised by
  parser/adapter tests; existing model coverage remains unchanged.
- UX02: finishListening added independently of cancel in Dart/native Android;
  hold/release and accessible toggle activation share one recording owner.
  Existing readiness vibration, permissions and lifecycle guards retained.
- UX03: existing screen/menu/camera reorganized; four actions remain present,
  microphone overlays preview only, results scroll separately from the preview.
- UX04: parser aliases/settings/help/prompted target flow added; existing aliases
  retained. A target-only response still passes the supported model catalog guard.
- UX05: existing stop path reused; shared paused state drives Stop/Resume label.
  Object repeat asks for fresh scanning; OCR repeat/restart uses captured text,
  not sentence-level continuation. Existing banknote freshness guard retained.
- UX06: shared serialized preference patches reuse existing storage/rate limits;
  settings draft saves only edited nonrate fields, preserving voice rate updates.
  Settings includes the same microphone control and contextual back handling.
- UX07: automated and APK results are recorded below when completed. Physical
  Android hold/release, TalkBack, audio interaction and target-user checks remain
  unverified; task checkboxes stay open until their full acceptance is satisfied.
- Package-first: no new reusable utility/package introduced; this extends the
  existing Flutter gesture/semantics controls, MethodChannel STT adapter and
  Riverpod/settings implementation using dependencies already present.


### Automated verification

- Parser/offline adapter focused suite: 20 passed, including finish versus cancel
  and target-only follow-up with explicit-command precedence.
- Settings focused suite: 7 passed, including persistence, serialized updates,
  failed loads/saves and stale-draft protection.
- UI/recording suites cover hold/release, early release, accessible toggle,
  preview stability, large text and command dispatch; integration tests additionally
  verify spoken rate persistence and settings/back preserving the active mode.
- Analyzer clean in the completed run; final combined checks and APK metadata
  below supersede intermediate results. Device checks remain pending.

Final combined automated result: `flutter analyze --no-pub` — no issues;
`flutter test` — 164 tests passed. Full on-device acceptance stays open.


| Task | Delivery status | Remaining acceptance |
| --- | --- | --- |
| UX01 | Source review complete | Re-audit if implementation scope changes. |
| UX02 | Source and gesture/adapter tests delivered | Actual microphone/TalkBack, interruption and permission matrix on Android. |
| UX03 | Layout and widget tests delivered | Physical orientation, scaling and target-user operation. |
| UX04 | Command parser/dispatch changes delivered | Voice accuracy and full spoken command matrix on device. |
| UX05 | Shared reading control delivered | Physical playback interruption, TalkBack interaction and all mode transitions. |
| UX06 | Rate/settings provider and integration tests delivered | Actual offline voice samples at limits and device settings navigation. |
| UX07 | Analyzer/test suite passed; internal APK build | Device evaluation and target-user acceptance. |


Final internal APK: `build/app/outputs/apk/release/seemate-banknote-internal.apk`.
Build: `tool/banknote/build_integrated_test.ps1`, successful including native
Kotlin compilation and release lint. SHA-256:
`272b2f47419c69abb520cc77c0f72938f1183e02311804e0eabe0e8b429aa3c5`.
After the final guide localization change, guide/microphone tests: 7 passed.
This is the existing internal model-enabled evaluation build, not redistribution
clearance. No APK installation or physical-device check was performed this turn.


### Physical-device feedback revision — 2026-11-30

This revision supersedes the earlier dedicated bottom Stop/Resume design.

- Keep the microphone icon size, but make the whole preview its opaque hit target;
  this is a transparent touch layer, not an opaque visual overlay.
- A quick touch pauses reading without STT or a microphone permission requirement.
  Holding records a command. Releasing/canceling does not automatically resume
  announcements. “Tiếp tục đọc”, explicit capture or selecting a mode resumes the
  requested action. Mode buttons provide touch fallback when STT is unavailable.
- Remove the separate Stop/Resume bar; retain voice Stop/Resume commands and the
  accessible microphone pause action. Update TalkBack semantics/instructions.
- Use identical preview geometry in idle, recognition, OCR, banknote and camera
  startup/error states. Expand preview height and preserve native aspect ratio
  using [BoxFit.cover](../lib/features/assistance/presentation/assistance_camera_panel.dart).
  The preview fills the viewport and may crop the edges.
- Banknote main panel retains denomination/state and critical failures, removing
  warning prose, technical expansion, Repeat and Resume buttons. Legal/model
  documentation remains. Camera permission/failure instructions stay accessible.
- Same stable banknote is announced again after a configurable 2-second interval
  only when current frames continue to confirm it. No timer replays stale results;
  low-confidence, multiple-note, missing-note, lifecycle and pause rules still apply.
- Verification includes preview-edge touch/hold, cross-mode position, aspect ratio,
  repeat cadence, fresh-frame evidence and pause/resume. On-device checks remain
  separate from widget/domain test evidence.

Device-feedback revision automated verification: 36/36 test files passed when run
in separate Flutter invocations (Windows resident compiler file-lock workaround).
Microphone edge-tap/hold, same-position layouts, minimal banknote panel and
current-frame automatic repeat are covered. Physical retest is still pending.


Device-feedback revision final evidence: 170 tests passed across36 isolated test
files; full `flutter analyze --no-pub` reports no issues. Final localized guide
suite:2 passed. Internal APK build successful (release lint included).
APK: `build/app/outputs/apk/release/seemate-ux-feedback-internal.apk`.
SHA-256: `438fcf0bd4bc47b752c2b6cce737e12fb32582065d17c024dc7a944241fe4001`.
This APK has not been installed or physically retested in this revision.
