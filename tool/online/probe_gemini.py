import argparse
import base64
import json
import os
from pathlib import Path
import re
import time
from urllib.error import HTTPError, URLError
from urllib.request import HTTPRedirectHandler, Request, build_opener

ROOT = Path(__file__).resolve().parents[2] / "docs/evaluation/online"
MODEL = "gemini-3.1-flash-lite"
STATUSES = ("recognized", "uncertain", "not_found_in_frame")
POSITIONS = ("left", "center", "right", "unknown")


def validate(result, task, target):
    if set(result) != {"status", "objects"} or result["status"] not in STATUSES:
        raise ValueError("invalid status or fields")
    objects = result["objects"]
    if not isinstance(objects, list) or len(objects) > (1 if task == "find" else 5):
        raise ValueError("invalid object count")
    if bool(objects) != (result["status"] == "recognized"):
        raise ValueError("status does not match objects")
    for item in objects:
        if set(item) != {"name", "position"} or item["position"] not in POSITIONS:
            raise ValueError("invalid object")
        name = item["name"]
        if not isinstance(name, str) or not 0 < len(name.strip()) <= 80:
            raise ValueError("invalid name")
        if task == "find" and name != target:
            raise ValueError("target mismatch")


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def main():
    cases = json.loads((ROOT / "cases.json").read_text(encoding="utf-8"))
    parser = argparse.ArgumentParser()
    parser.add_argument("case", choices=cases)
    parser.add_argument("--live", action="store_true")
    args = parser.parse_args()
    case = cases[args.case]
    task, target = case["task"], case.get("target")
    image = (ROOT / case["image"]).read_bytes()
    if not image.startswith(b"\xff\xd8") or len(image) > 2 * 1024 * 1024:
        parser.error("invalid JPEG")
    validate(case["expected"], task, target)
    if not args.live:
        print(f"{args.case}: JPEG and expected result valid; zero API requests")
        return 0
    key = os.environ.get("GEMINI_API_KEY")
    model = os.environ.get("GEMINI_MODEL", MODEL)
    if not key or not re.fullmatch(r"gemini-[a-z0-9.-]+", model):
        parser.error("set GEMINI_API_KEY and a valid GEMINI_MODEL")
    prompt = (ROOT / "prompt.txt").read_text(encoding="utf-8")
    schema = json.loads((ROOT / "response.schema.json").read_text(encoding="utf-8"))
    body = {
        "systemInstruction": {"parts": [{"text": prompt}]},
        "contents": [{"parts": [
            {"text": json.dumps({"task": task, "target": target}, ensure_ascii=False)},
            {"inlineData": {"mimeType": "image/jpeg", "data": base64.b64encode(image).decode()}},
        ]}],
        "generationConfig": {
            "responseMimeType": "application/json",
            "responseJsonSchema": schema,
            "maxOutputTokens": 512,
        },
    }
    request = Request(
        f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "x-goog-api-key": key},
    )
    started = time.monotonic()
    try:
        with build_opener(NoRedirect()).open(request, timeout=15) as response:
            envelope = json.loads(response.read(256 * 1024))
        candidate = envelope["candidates"][0]
        if candidate.get("finishReason") != "STOP":
            raise ValueError("incomplete response")
        result = json.loads("".join(
            part.get("text", "") for part in candidate["content"]["parts"]
            if not part.get("thought")
        ))
        validate(result, task, target)
    except HTTPError as error:
        print(f"upstream HTTP {error.code}; no retry")
        return 1
    except (URLError, TimeoutError, ValueError, KeyError, IndexError, TypeError):
        print("transport or response validation failed; no retry")
        return 1
    print(json.dumps({
        "case": args.case, "model": model,
        "elapsedMs": round((time.monotonic() - started) * 1000),
        "result": result, "matchesFixture": result == case["expected"],
        "usage": {key: envelope.get("usageMetadata", {}).get(key)
                  for key in ("promptTokenCount", "candidatesTokenCount", "totalTokenCount")},
    }, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
