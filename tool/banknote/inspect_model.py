"""Inspect the pinned ONNX banknote artifact without loading PyTorch pickle files.

Install onnx, onnxruntime and numpy in an isolated environment first.
This command writes structural metadata and synthetic smoke results only.
It is not a banknote accuracy benchmark.
"""
import argparse
import ast
import hashlib
import json
import platform
import time
from pathlib import Path

import numpy as np
import onnx
import onnxruntime as ort


def inspect(path):
    model = onnx.load(str(path), load_external_data=False)
    onnx.checker.check_model(model)
    metadata = {item.key: item.value for item in model.metadata_props}
    names = ast.literal_eval(metadata.get("names", "{}"))
    session = ort.InferenceSession(str(path), providers=["CPUExecutionProvider"])
    inputs = [{"name": x.name, "shape": x.shape, "type": x.type}
              for x in session.get_inputs()]
    outputs = [{"name": x.name, "shape": x.shape, "type": x.type}
               for x in session.get_outputs()]
    if len(inputs) != 1 or inputs[0]["type"] != "tensor(float)":
        raise ValueError("Expected one float input; review adapter contract")
    shape = inputs[0]["shape"]
    if any(not isinstance(value, int) or value <= 0 for value in shape):
        raise ValueError("Dynamic input requires an explicit fixture")
    probes = []
    for label, value in [("black", 0.0), ("gray", 114 / 255), ("white", 1.0)]:
        tensor = np.full(shape, value, dtype=np.float32)
        started = time.perf_counter()
        predictions = session.run(None, {inputs[0]["name"]: tensor})
        elapsed = (time.perf_counter() - started) * 1000
        probes.append({"input": label, "milliseconds": round(elapsed, 2),
                       "outputs": [{"shape": list(p.shape),
                                    "finite": bool(np.isfinite(p).all()),
                                    "min": float(p.min()), "max": float(p.max()),
                                    "max_class_score": float(p[:, 4:, :].max())
                                    if p.ndim == 3 and p.shape[1] == 13 else None}
                                   for p in predictions]})
    return {"sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "size_bytes": path.stat().st_size, "producer": model.producer_name,
            "producer_version": model.producer_version,
            "opsets": [{"domain": x.domain, "version": x.version}
                       for x in model.opset_import],
            "metadata": metadata,
            "class_mapping": {str(k): v for k, v in names.items()},
            "inputs": inputs, "outputs": outputs,
            "probe_environment": {"platform": platform.platform(),
                                  "python": platform.python_version(),
                                  "onnx": onnx.__version__, "onnxruntime": ort.__version__,
                                  "provider": "CPUExecutionProvider"},
            "synthetic_smoke_only": probes}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    result = inspect(args.model)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n",
                           encoding="utf-8")
    print(json.dumps({"sha256": result["sha256"], "inputs": result["inputs"],
                      "outputs": result["outputs"], "class_mapping": result["class_mapping"]},
                     ensure_ascii=False))
