---
type: Project Memory
title: Decision Changes
description: Accepted or superseded decisions that change future implementation choices.
tags: [okf-memory, flutter-agentic-starter, decisions]
timestamp: 2026-12-02T00:00:00+07:00
memory_category: decision-changes
merged_through: 2026-11-30
---

# Current Decisions

* Use a root [OKF memory bundle](/index.md) as the durable project memory source of truth.
* Organize consolidated long-term memory by category files under [base](/base/), not one monolithic base file.
* Manage daily rollover through agent skill instructions, not an app runtime change or automation script.
* Keep OKF memory docs-only: no Flutter app runtime or package dependency changes.
* Aggressive typing is a future-code guardrail first, not a retroactive app-wide refactor unless explicitly requested.
* Riverpod 2 supersedes Signals 7 for presentation state. Use providers/notifiers and `AsyncValue`; do not mix Signals with Riverpod in a feature.
* Session authentication is intentionally volatile until platform secure storage is implemented.
* `signals_lint` is enabled as an analyzer plugin. It requires the compatible Injectable 3 and Freezed 4 prerelease generator line until Freezed 4 is stable.
* Detection v1 covers 16 EfficientDet-Lite0 classes. Recognition and the target picker share the same catalog. Wallet, Keys, and Bread are deferred to a future model upgrade.
* `seemateModelDir` selects the local evaluation build that packages MediaPipe Tasks and the exact int8 model and removes the INTERNET permission. The regular build returns a typed missing-model result while privacy and artifact distribution decisions are pending.
* Zipformer Vietnamese 30M int8 is the sole bundled offline command model. The user reported fairly stable command execution on Realme 5i. Upstream model is CC-BY-NC-ND-4.0 and needs licensing review before product distribution.

* User authorized main-app banknote integration I01–I07 as internal evaluation before production quality/licensing closure. Keep a separate test package and full offline object/OCR/voice capabilities.
* User accepts considering AGPL for banknote distribution; this is not yet distribution clearance. Audited ONNX metadata says AGPL-3.0 while the model card says MIT.
* User selected DangKhoa09/yolo26-vietnamese-money for planned single-note, nine-denomination continuous offline recognition. Evaluate best.onnx first and best.pt for reference/export; selection is complete, implementation/licensing/artifact/device validation remain pending.
* User removed the optional cloud-recognition extension and its test backend; keep the on-device assistance flows.
* Remove the inherited city-loading demo and its route; retain shared infrastructure used by SeeMate AI.
