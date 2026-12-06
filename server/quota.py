"""Persistent request limits for the hosted SeeMate proxy."""
import asyncio
from datetime import timedelta
from urllib.parse import urlsplit


_MINUTE = timedelta(minutes=1)
_LOCK = "SELECT pg_advisory_xact_lock(hashtext('seemate_online_quota_v1'))"


class QuotaUnavailable(Exception):
    pass


class PostgresQuota:
    """Atomically reserves capacity before a Google request can leave the proxy."""

    def __init__(self, database_url, *, rpm=12, rpd=300):
        self._database_url = database_url
        self._rpm = rpm
        self._rpd = rpd
        self._pool = None

    async def start(self):
        import asyncpg

        self._driver_errors = (asyncpg.PostgresError, asyncpg.InterfaceError, OSError, TimeoutError)
        try:
            self._pool = await asyncpg.create_pool(
                self._database_url, min_size=1, max_size=3,
                timeout=10, command_timeout=5,
            )
            async with self._pool.acquire() as connection, connection.transaction():
                await connection.execute(_LOCK)
                await connection.execute("""
                    CREATE TABLE IF NOT EXISTS seemate_quota_events_v1 (
                        reserved_at timestamptz NOT NULL
                    )
                """)
        except self._driver_errors:
            self.close()
            raise QuotaUnavailable from None

    def close(self):
        if self._pool is not None:
            self._pool.terminate()
            self._pool = None

    async def reserve(self):
        try:
            async with asyncio.timeout(3):
                return await self._reserve()
        except self._driver_errors:
            raise QuotaUnavailable from None

    async def _reserve(self):
        async with self._pool.acquire() as connection, connection.transaction():
            # Across overlapping deploys, the second transaction counts only
            # after the first has committed its reservation.
            await connection.execute(_LOCK)
            windows = await connection.fetchrow("""
                SELECT instant,
                       date_trunc('day', instant, 'America/Los_Angeles') AS midnight
                FROM (SELECT clock_timestamp() AS instant) AS current_clock
            """)
            now = windows["instant"]
            minute = now - _MINUTE
            midnight = windows["midnight"]
            await connection.execute(
                "DELETE FROM seemate_quota_events_v1 WHERE reserved_at < $1", min(minute, midnight),
            )
            counts = await connection.fetchrow("""
                SELECT count(*) FILTER (WHERE reserved_at > $1) AS minute,
                       count(*) FILTER (WHERE reserved_at >= $2) AS day
                FROM seemate_quota_events_v1
            """, minute, midnight)
            if counts["minute"] >= self._rpm or counts["day"] >= self._rpd:
                return False
            await connection.execute(
                "INSERT INTO seemate_quota_events_v1 (reserved_at) VALUES ($1)", now,
            )
            return True


def hosted_quota_from_environment(environment):
    mode = environment.get("SEEMATE_PROXY_MODE", "lan")
    if mode == "lan" and environment.get("RENDER") != "true":
        return None
    if mode != "https":
        raise ValueError("https_proxy_mode_required")
    database_url = environment.get("DATABASE_URL", "")
    parsed = urlsplit(database_url)
    if parsed.scheme not in {"postgres", "postgresql"} or not parsed.hostname or not parsed.path.lstrip("/"):
        raise ValueError("invalid_database_url")
    return PostgresQuota(database_url)
