"""Gemini transport. Only the server reads the API key."""
import base64
import json
import logging
from pathlib import Path
import re

from aiohttp import ClientSession

ASSETS = Path(__file__).resolve().parents[1] / "docs/evaluation/online"
DEFAULT_MODEL = "gemini-3.1-flash-lite"
LOGGER = logging.getLogger(__name__)


def _rejection_reason(data):
    """Classify Google errors without logging their raw content."""
    try:
        error = json.loads(data)["error"]
        if any(isinstance(detail, dict) and detail.get("reason") == "API_KEY_INVALID"
               for detail in error.get("details", [])):
            return "api_key_invalid"
        status = error.get("status")
        if status == "FAILED_PRECONDITION":
            message = error.get("message", "")
            if isinstance(message, str) and "location is not supported" in message.lower():
                return "location_not_supported"
            return "failed_precondition"
        if status == "INVALID_ARGUMENT":
            return "invalid_argument"
    except (ValueError, KeyError, TypeError, AttributeError):
        pass
    return "unknown"


class UpstreamError(Exception):
    def __init__(self, status, code):
        self.status = status
        self.code = code


class Gemini:
    def __init__(self, session: ClientSession, key: str, model: str):
        key = key.strip()
        if not re.fullmatch(r"[!-~]+", key) or any(quote in key for quote in ("'", '"')):
            raise ValueError("invalid_api_key_format")
        if not re.fullmatch(r"gemini-[a-z0-9.-]+", model):
            raise ValueError("invalid_model_format")
        self.session = session
        self.key = key
        self.url = (
            "https://generativelanguage.googleapis.com/v1beta/models/"
            f"{model}:generateContent"
        )
        self.prompt = (ASSETS / "prompt.txt").read_text(encoding="utf-8")
        self.schema = json.loads((ASSETS / "response.schema.json").read_text(encoding="utf-8"))

    def payload(self, image, task, target):
        return {
            "systemInstruction": {"parts": [{"text": self.prompt}]},
            "contents": [{"parts": [
                {"text": json.dumps({"task": task, "target": target}, ensure_ascii=False)},
                {"inlineData": {"mimeType": "image/jpeg", "data": base64.b64encode(image).decode()}},
            ]}],
            "generationConfig": {
                "responseMimeType": "application/json",
                "responseJsonSchema": self.schema,
                "maxOutputTokens": 512,
            },
        }

    async def detect(self, image, task, target):
        async with self.session.post(
            self.url, json=self.payload(image, task, target),
            headers={"x-goog-api-key": self.key}, allow_redirects=False,
        ) as response:
            if response.status == 429:
                raise UpstreamError(429, "quota_exceeded")
            if response.status != 200:
                reason = "unknown"
                if response.status == 400:
                    data = await response.content.read(8193)
                    if len(data) <= 8192:
                        reason = _rejection_reason(data)
                LOGGER.warning("Gemini returned HTTP %s (%s)", response.status, reason)
                raise UpstreamError(502, "upstream_error")
            data = bytearray()
            async for block in response.content.iter_chunked(8192):
                data.extend(block)
                if len(data) > 256 * 1024:
                    raise UpstreamError(502, "invalid_upstream_response")
        try:
            candidate = json.loads(data)["candidates"][0]
            if candidate.get("finishReason") != "STOP":
                raise ValueError
            return json.loads("".join(
                part.get("text", "") for part in candidate["content"]["parts"]
                if not part.get("thought")
            ))
        except (ValueError, KeyError, IndexError, TypeError, AttributeError):
            raise UpstreamError(502, "invalid_upstream_response") from None
