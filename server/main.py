"""SeeMate proxy for LAN and hosted HTTPS builds."""
import asyncio
from collections import deque
from datetime import datetime
from email import policy
from email.parser import BytesParser
from io import BytesIO
import logging
import os
import re
import time
from zoneinfo import ZoneInfo

from aiohttp import ClientError, ClientSession, ClientTimeout, web
from PIL import Image, UnidentifiedImageError

from .gemini import DEFAULT_MODEL, Gemini, UpstreamError
from .quota import QuotaUnavailable, hosted_quota_from_environment

LOGGER = logging.getLogger(__name__)

MAX_IMAGE = 2 * 1024 * 1024
MAX_BODY = MAX_IMAGE + 16 * 1024
MAX_EDGE = 4096
REQUEST_ID = re.compile(r"[A-Za-z0-9_-]{1,80}")
STATUSES = {"recognized", "uncertain", "not_found_in_frame"}
POSITIONS = {"left", "center", "right", "unknown"}
GEMINI = web.AppKey("gemini", object)


def read_parts(content_type, body):
    message = BytesParser(policy=policy.default).parsebytes(
        b"Content-Type: " + content_type.encode("ascii") + b"\r\n\r\n" + body
    )
    if not message.is_multipart() or message.defects:
        raise ValueError
    fields = {}
    for part in message.iter_parts():
        name = part.get_param("name", header="content-disposition")
        if (
            part.get_content_disposition() != "form-data"
            or name not in {"image", "requestId", "task", "target", "language"}
            or name in fields or part.defects or part.is_multipart()
            or part.get("Content-Transfer-Encoding") is not None
        ):
            raise ValueError
        data = part.get_payload(decode=True)
        if name != "image" and len(data) > 512:
            raise ValueError
        fields[name] = data if name == "image" else data.decode("utf-8")
    return fields


def normalize_jpeg(data):
    if len(data) > MAX_IMAGE:
        raise UpstreamError(413, "image_too_large")
    try:
        with Image.open(BytesIO(data), formats=["JPEG"]) as image:
            if max(image.size) > MAX_EDGE:
                raise UpstreamError(413, "image_too_large")
            image.load()
            output = BytesIO()
            # Re-encoding strips metadata and data appended after the JPEG.
            image.convert("RGB").save(output, format="JPEG", quality=80)
            encoded = output.getvalue()
    except Image.DecompressionBombError:
        raise UpstreamError(413, "image_too_large") from None
    except (UnidentifiedImageError, OSError, ValueError):
        raise UpstreamError(415, "invalid_image") from None
    if len(encoded) > MAX_IMAGE:
        raise UpstreamError(413, "image_too_large")
    return encoded


def valid_result(result, task, target):
    if not isinstance(result, dict) or set(result) != {"status", "objects"}:
        return False
    status, objects = result["status"], result["objects"]
    if not isinstance(status, str) or status not in STATUSES or not isinstance(objects, list):
        return False
    if bool(objects) != (status == "recognized") or len(objects) > (1 if task == "find" else 5):
        return False
    return all(
        isinstance(item, dict) and set(item) == {"name", "position"}
        and isinstance(item["name"], str) and 0 < len(item["name"].strip()) <= 80
        and item["name"].isprintable()
        and isinstance(item["position"], str) and item["position"] in POSITIONS
        and (task != "find" or item["name"] == target)
        for item in objects
    )


def create_app(upstream=None, *, timeout=15, rpm=12, rpd=100, concurrency=None, hosted_quota=None):
    if concurrency is None:
        concurrency = 3 if hosted_quota is not None else 2
    app = web.Application(
        client_max_size=MAX_BODY, handler_args={"auto_decompress": False},
    )
    calls = deque()
    day = None
    daily_calls = 0
    active = 0
    pacific = ZoneInfo("America/Los_Angeles")

    if hosted_quota is not None:
        async def quota_context(_application):
            await hosted_quota.start()
            try:
                yield
            finally:
                hosted_quota.close()
        app.cleanup_ctx.append(quota_context)

    if upstream is not None:
        app[GEMINI] = upstream
    else:
        async def upstream_context(application):
            async with ClientSession(timeout=ClientTimeout(total=timeout), trust_env=False) as session:
                application[GEMINI] = Gemini(
                    session, os.environ.get("GEMINI_API_KEY", ""),
                    os.environ.get("GEMINI_MODEL", DEFAULT_MODEL),
                )
                yield
        app.cleanup_ctx.append(upstream_context)

    async def health(_request):
        return web.json_response({"status": "ok"})

    async def detect(request):
        nonlocal active, day, daily_calls
        request_id = None

        def error(status, code):
            LOGGER.warning("Detection rejected: HTTP %s (%s)", status, code)
            return web.json_response({"requestId": request_id, "error": {"code": code}}, status=status)

        if request.content_type != "multipart/form-data" or request.headers.get("Content-Encoding", "identity") != "identity":
            return error(415, "unsupported_media_type")
        if active >= concurrency:
            return error(429, "busy")
        active += 1
        try:
            async with asyncio.timeout(10):
                body = await request.read()
            fields = read_parts(request.headers["Content-Type"], body)
            candidate = fields.get("requestId", "")
            if not REQUEST_ID.fullmatch(candidate):
                return error(400, "invalid_request")
            request_id = candidate
            task = fields.get("task")
            target = fields.get("target")
            if (
                task not in {"analyze", "find"} or fields.get("language") != "vi"
                or "image" not in fields
                or (task == "find" and (not target or not target.strip()
                                        or len(target) > 80 or not target.isprintable()))
                or (task == "analyze" and target is not None)
            ):
                return error(400, "invalid_request")
            if hosted_quota is None:
                now = time.monotonic()
                today = datetime.now(pacific).date()
                if day != today:
                    day, daily_calls = today, 0
                while calls and now - calls[0] >= 60:
                    calls.popleft()
                if len(calls) >= rpm or daily_calls >= rpd:
                    return error(429, "quota_exceeded")
                image = normalize_jpeg(fields["image"])
                calls.append(now)
                daily_calls += 1
            else:
                image = normalize_jpeg(fields["image"])
                if not await hosted_quota.reserve():
                    return error(429, "quota_exceeded")
            try:
                async with asyncio.timeout(timeout):
                    result = await request.app[GEMINI].detect(image, task, target)
            except TimeoutError:
                return error(504, "upstream_timeout")
            except (ClientError, ValueError) as failure:
                LOGGER.warning("Gemini request failed: %s", type(failure).__name__)
                return error(502, "upstream_error")
            if not valid_result(result, task, target):
                return error(502, "invalid_upstream_response")
            return web.json_response({"requestId": request_id, **result})
        except web.HTTPRequestEntityTooLarge:
            return error(413, "image_too_large")
        except TimeoutError:
            return error(408, "request_timeout")
        except (ValueError, TypeError):
            return error(400, "invalid_request")
        except UpstreamError as failure:
            return error(failure.status, failure.code)
        except QuotaUnavailable:
            return error(503, "quota_unavailable")
        finally:
            active -= 1

    app.router.add_get("/health", health)
    app.router.add_post("/v1/detect", detect)
    return app


if __name__ == "__main__":
    try:
        hosted_quota = hosted_quota_from_environment(os.environ)
        web.run_app(
            create_app(hosted_quota=hosted_quota),
            host=os.environ.get("HOST", "127.0.0.1"),
            port=int(os.environ.get("PORT", "8787")),
            access_log=None, handler_cancellation=True,
        )
    except ValueError as failure:
        if failure.args == ("invalid_api_key_format",):
            raise SystemExit(
                "invalid_api_key_format: Enter the key on one line without quotes or spaces."
            ) from None
        raise SystemExit(
            "invalid_proxy_config: Check GEMINI_API_KEY, GEMINI_MODEL, HOST, PORT, "
            "SEEMATE_PROXY_MODE and DATABASE_URL."
        ) from None
    except QuotaUnavailable:
        raise SystemExit("quota_unavailable: Check the PostgreSQL connection.") from None
    except OSError as failure:
        code = getattr(failure, "winerror", None) or failure.errno
        raise SystemExit(
            f"proxy_bind_failed (OS {code}): Check HOST, PORT and address availability."
        ) from None
