import asyncio
import os
import unittest
from urllib.parse import parse_qsl, urlencode, urlsplit
from uuid import uuid4

from server.quota import PostgresQuota, hosted_quota_from_environment


class HostedQuotaConfigurationTests(unittest.TestCase):
    def test_local_default_and_explicit_lan_preserve_in_memory_quota(self):
        self.assertIsNone(hosted_quota_from_environment({}))
        self.assertIsNone(hosted_quota_from_environment({"SEEMATE_PROXY_MODE": "lan"}))

    def test_render_requires_explicit_mode_and_postgres(self):
        for environment in (
            {"RENDER": "true"},
            {"RENDER": "true", "SEEMATE_PROXY_MODE": "lan"},
            {"RENDER": "true", "SEEMATE_PROXY_MODE": "https"},
            {"SEEMATE_PROXY_MODE": "https", "DATABASE_URL": "sqlite:///tmp/quota"},
        ):
            with self.subTest(environment=environment), self.assertRaises(ValueError):
                hosted_quota_from_environment(environment)
        self.assertIsInstance(hosted_quota_from_environment({
            "RENDER": "true", "SEEMATE_PROXY_MODE": "https",
            "DATABASE_URL": "postgresql://db.example/test?sslmode=require",
        }), PostgresQuota)


@unittest.skipUnless(os.environ.get("SEEMATE_TEST_DATABASE_URL"), "set an isolated PostgreSQL test DSN")
class PostgresQuotaTests(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        import asyncpg

        dsn = os.environ["SEEMATE_TEST_DATABASE_URL"]
        self.schema = "seemate_quota_test_" + uuid4().hex
        self.connection = await asyncpg.connect(dsn)
        self.addAsyncCleanup(self.connection.close)
        await self.connection.execute(f"CREATE SCHEMA {self.schema}")
        self.addAsyncCleanup(self.connection.execute, f"DROP SCHEMA {self.schema} CASCADE")
        url = urlsplit(dsn)
        query = dict(parse_qsl(url.query))
        query["search_path"] = self.schema
        self.dsn = url._replace(query=urlencode(query)).geturl()

    async def test_parallel_reservations_and_restart_preserve_minute_quota(self):
        first = PostgresQuota(self.dsn, rpm=1, rpd=10)
        second = PostgresQuota(self.dsn, rpm=1, rpd=10)
        self.addCleanup(first.close)
        self.addCleanup(second.close)
        await first.start()
        await second.start()
        reservations = await asyncio.gather(first.reserve(), second.reserve())
        self.assertCountEqual(reservations, [True, False])
        first.close()
        await first.start()
        self.assertFalse(await first.reserve())

    async def test_restart_preserves_day_quota_after_minute_window_passes(self):
        quota = PostgresQuota(self.dsn, rpm=10, rpd=1)
        self.addCleanup(quota.close)
        await quota.start()
        self.assertTrue(await quota.reserve())
        quota.close()
        await quota.start()
        self.assertFalse(await quota.reserve())

        await self.connection.execute(f"""
            UPDATE {self.schema}.seemate_quota_events_v1
               SET reserved_at = date_trunc('day', now(), 'America/Los_Angeles') - interval '2 minutes'
        """)
        self.assertTrue(await quota.reserve())
        self.assertEqual(await self.connection.fetchval(
            f"SELECT count(*) FROM {self.schema}.seemate_quota_events_v1",
        ), 1)
