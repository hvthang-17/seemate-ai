# YOLO26 Vietnamese Money: artifact audit

Audit date: 2026-11-30. This is M02 structural evidence and a desktop M03 smoke
probe, not a passing license gate, Android benchmark or denomination-quality test.

## Artifact fixed for evaluation

- Selected repository: [DangKhoa09/yolo26-vietnamese-money](https://huggingface.co/DangKhoa09/yolo26-vietnamese-money/tree/86243a744a45cf9e604133caf329cb10b237bc84).
- Revision: `86243a744a45cf9e604133caf329cb10b237bc84`.
- File: `best.onnx`, 9,860,203 bytes.
- SHA-256: `d1783669c864c1b2e93cb75ee261c0cd53bdbe7be0530f156bc142c78c7802a9`.
- Local evaluation copy: `.dart_tool/seemate-banknote/model/best.onnx` (ignored,
  downloaded from the pinned revision). No PyTorch `.pt` pickle was executed.
- Full structural evidence: [model-inspection.json](model-inspection.json).

## Actual tensor and class contract

ONNX checker passed. Producer `pytorch 2.14.1`, default ONNX opset18, exporter
metadata `Ultralytics 8.4.216`, task `detect`, head `Detect`, `end2end=False`.
Input `images`: float32 `[1,3,640,640]`; output `output0`: float32 `[1,13,8400]`.

| Model class ID | VND denomination |
| --- | --- |
| 0 | 1,000 |
| 1 | 10,000 |
| 2 | 100,000 |
| 3 | 2,000 |
| 4 | 20,000 |
| 5 | 200,000 |
| 6 | 5,000 |
| 7 | 50,000 |
| 8 | 500,000 |

This ID order is lexical, not denomination ascending. Read it from metadata;
never infer it from the README's ascending display list.

The exact artifact is **not** end-to-end/NMS-free output despite the model-card
architecture description. It needs score filtering and NMS. Four box channels
are decoded center-x, center-y, width, height in input pixels followed by nine
sigmoid class scores; there is no separate objectness channel. This is consistent
with the [exporter's Detect head at v8.4.216](https://github.com/ultralytics/ultralytics/blob/v8.4.216/ultralytics/nn/modules/head.py).
Use RGB float32/255, NCHW, aspect-preserving resize/letterbox padding114,
then map boxes back to the original upright image. Verify image preprocessing
and decoder parity against the reference before trusting camera results.

## Desktop smoke evidence

`onnxruntime 1.32.0` CPU on Windows x64 loaded the model and ran black, gray114
and white synthetic tensors. All output tensors were finite with the expected
shape; per-probe durations and maximum class scores are in the JSON.
These are single synthetic runs, not stable latency statistics. They do not
measure real-banknote accuracy, both-side coverage, Android performance or
false acceptance over real negative scenes.

Reproduce from repository root in PowerShell (Python3.11 used for this audit):

```powershell
python tool/banknote/fetch_model.py
python -m pip install --target .dart_tool/seemate-banknote/python onnx==1.23.2 onnxruntime==1.32.0 numpy==2.4.6
$env:PYTHONPATH = (Resolve-Path .dart_tool/seemate-banknote/python).Path
python tool/banknote/inspect_model.py .dart_tool/seemate-banknote/model/best.onnx --output docs/evaluation/banknote/model-inspection.json
```

The JSON records library versions and environment. Timing values will vary.
The isolated target install does not alter application dependencies.

## Licensing/provenance: gate G0 remains unresolved

- The [model card](https://huggingface.co/DangKhoa09/yolo26-vietnamese-money/blob/86243a744a45cf9e604133caf329cb10b237bc84/README.md)
  declares MIT, but **the downloaded ONNX metadata declares AGPL-3.0** and links
  Ultralytics. Do not label the complete model integration MIT-cleared.
- [Ultralytics licensing guidance](https://www.ultralytics.com/license) describes
  AGPL publication obligations or Enterprise licensing for proprietary use.
  Resolve the applicable distribution terms; downloading/inspecting the model
  is not permission to distribute it with this repository's MIT label.
- The cited [BlindTrix dataset](https://universe.roboflow.com/blindtrix/money_vn_regconization-2-cumhs)
  currently declares CC BY4.0 and lists nine labels. Preserve attribution if used.
  Its overview shows4,030 images while the model card claims10,116; the exact
  training/export dataset version and augmentation count are not established.
  Do not substitute either count as a verified training-set manifest.

G0 is structurally inspected but **not passed** until licensing and provenance
are resolved. G1 is **not evaluated**: no physical Android inference, banknote
samples, both-side checks, precision/recall or stop/latency/device acceptance
were performed by this audit. Do not mark the full UI milestone complete.

## M04 pilot preparation

[pilot-manifest.csv](pilot-manifest.csv) is a header-only collection template,
not a dataset. No banknote images were collected in this audit. Keep image
files outside Git and avoid exposing serial numbers or other private content.

Use separate physical notes and capture sessions across validation/test where
possible. `split` is `pilot`, `validation` or `test`; denominations are one of
the nine numeric values above; negative scenes leave denomination/side empty.
`side` is `front` or `back`; rotations0/90/180/270. Record actual lighting and
condition (flat/worn/folded/occluded/glare), source device, ground-truth count
and negative category. Use pseudonymous physical-note IDs, never serial numbers.

Follow [feature evaluation requirements](../../../tasks/prd-vietnamese-banknote-recognition.md#61-kế-hoạch-kiểm-chứng-và-tiêu-chí-dự-kiến)
and the [shared protocol](../../evaluation-protocol.md). A pilot of360 positive
and100 negative images is only a proposed starting size, not evidence already
collected or proof of release readiness.
