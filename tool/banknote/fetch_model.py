"""Fetch only the audited ONNX artifact into ignored local evaluation storage."""
import argparse
import hashlib
import urllib.request
from pathlib import Path

REVISION = "86243a744a45cf9e604133caf329cb10b237bc84"
SHA256 = "d1783669c864c1b2e93cb75ee261c0cd53bdbe7be0530f156bc142c78c7802a9"
URL = ("https://huggingface.co/DangKhoa09/yolo26-vietnamese-money/resolve/"
       + REVISION + "/best.onnx")
MAX_BYTES = 12 * 1024 * 1024


def fetch(destination):
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = destination.with_suffix(".download")
    try:
        with urllib.request.urlopen(URL, timeout=60) as response, temporary.open("wb") as output:
            size = 0
            digest = hashlib.sha256()
            while chunk := response.read(128 * 1024):
                size += len(chunk)
                if size > MAX_BYTES:
                    raise ValueError("Model exceeds audited size limit")
                digest.update(chunk)
                output.write(chunk)
        if digest.hexdigest() != SHA256:
            raise ValueError("Model checksum does not match pinned artifact")
        temporary.replace(destination)
    finally:
        temporary.unlink(missing_ok=True)
    print(f"Verified {destination.name}: {SHA256}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path,
                        default=Path(".dart_tool/seemate-banknote/model/best.onnx"))
    fetch(parser.parse_args().output)
