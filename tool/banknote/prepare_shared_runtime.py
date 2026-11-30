"""Derive a JNI/Java-only ORT AAR after proving its core matches pinned Sherpa."""
import argparse
import hashlib
import json
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

ORT_SHA = "01518867f78241138b6aa25925802e843a4fa9085af8d303d49e35bbb52aff4d"
SHERPA_SHA = "a8d09d1d32f3eb8520482c6d3d43fae674681c5b050385967c70a3c2c9bf0ee7"
ABIS = ("arm64-v8a", "armeabi-v7a", "x86", "x86_64")

def sha(data):
    return hashlib.sha256(data).hexdigest()

def prepare(ort, sherpa, output, license_path, notices_path):
    ort_data, sherpa_data = ort.read_bytes(), sherpa.read_bytes()
    if sha(ort_data) != ORT_SHA or sha(sherpa_data) != SHERPA_SHA:
        raise ValueError("Runtime input checksum mismatch")
    if output.resolve() in (ort.resolve(), sherpa.resolve()):
        raise ValueError("Output must not replace inputs")
    cores = {f"jni/{abi}/libonnxruntime.so" for abi in ABIS}
    hashes = {}
    with ZipFile(ort) as source, ZipFile(sherpa) as voice:
        for abi in ABIS:
            name = f"jni/{abi}/libonnxruntime.so"
            content = source.read(name)
            if content != voice.read(name):
                raise ValueError(f"Shared core differs for {abi}")
            hashes[abi] = sha(content)
            if f"jni/{abi}/libonnxruntime4j_jni.so" not in source.namelist():
                raise ValueError(f"Missing ORT Java JNI for {abi}")
        license_data = license_path.read_bytes()
        notices_data = notices_path.read_bytes()
        if b"MIT License" not in license_data or not notices_data:
            raise ValueError("Supply upstream license and third-party notices")
        output.parent.mkdir(parents=True, exist_ok=True)
        with ZipFile(output, "w", compression=ZIP_DEFLATED) as dest:
            for entry in source.infolist():
                if entry.filename not in cores:
                    dest.writestr(entry, source.read(entry))
            dest.writestr("META-INF/LICENSE-onnxruntime", license_data)
            dest.writestr("META-INF/ThirdPartyNotices-onnxruntime.txt", notices_data)
            dest.writestr("seemate-shared-runtime.json", json.dumps({
                "ort_sha256": ORT_SHA, "sherpa_sha256": SHERPA_SHA,
                "shared_core_sha256_by_abi": hashes,
                "operation": "omit identical libonnxruntime.so; use pinned Sherpa copy",
                "notice_source": "onnxruntime Python wheel1.32.0; unmatched SDK1.28.2 snapshot",
                "notice_license_sha256": sha(license_data), "notice_third_party_sha256": sha(notices_data),
                "redistribution_clearance": "UNRESOLVED; internal diagnostic only",
            }, sort_keys=True, indent=2))
    return {"output_sha256": sha(output.read_bytes()), "shared_core_sha256_by_abi": hashes}

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ort-aar", required=True, type=Path)
    parser.add_argument("--sherpa-aar", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--license", required=True, type=Path)
    parser.add_argument("--notices", required=True, type=Path)
    args = parser.parse_args()
    print(json.dumps(prepare(args.ort_aar, args.sherpa_aar, args.output, args.license, args.notices), indent=2))
