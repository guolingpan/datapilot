"""
redis_service 测试 — 不依赖真实 Redis，全部用 fake client 驱动。

覆盖：
  1. _try_redis 三条路径：
     a. 连接成功 + body 正常  → yield 真实 client
     b. 连接失败             → yield None（调用方可短路），异常不外抛
     c. 连接成功 + body 抛错  → 异常被吞掉（优雅降级），不外抛
     （单 yield 结构回归保护——双 yield 会抛 RuntimeError）
  2. TTL 默认值与显式覆盖（DDL / context / query result）
  3. 缓存键规范化（SQL 大小写/空白归一）

运行：
    cd /Users/mac/Desktop/code/datapilot
    .venv/bin/python -m pytest backend/tests/test_redis_service.py -q
"""
from __future__ import annotations

import json
import logging
import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", ".."))

import backend.services.redis_service as rs


# ---------------------------------------------------------------------------
# Fake Redis client
# ---------------------------------------------------------------------------

class FakeRedisClient:
    """最小可用的 redis.asyncio.Redis 替身，记录调用。"""

    def __init__(self, get_result=None, raise_on: str | None = None):
        self.get_result = get_result
        self.raise_on = raise_on  # "get" | "setex" | "delete"
        self.setex_calls: list[tuple] = []
        self.delete_calls: list[str] = []
        self.get_calls: list[str] = []

    async def get(self, key):
        self.get_calls.append(key)
        if self.raise_on == "get":
            raise ConnectionError("redis get failed")
        return self.get_result

    async def setex(self, key, ttl, value):
        if self.raise_on == "setex":
            raise ConnectionError("redis setex failed")
        self.setex_calls.append((key, ttl, value))

    async def delete(self, key):
        if self.raise_on == "delete":
            raise ConnectionError("redis delete failed")
        self.delete_calls.append(key)


def patch_get_redis(monkeypatch, client):
    async def _fake_get_redis():
        if isinstance(client, Exception):
            raise client
        return client
    monkeypatch.setattr(rs, "get_redis", _fake_get_redis)


# ---------------------------------------------------------------------------
# 1. _try_redis 三条路径
# ---------------------------------------------------------------------------

class TestTryRedisPaths:
    @pytest.mark.asyncio
    async def test_success_yields_client(self, monkeypatch):
        client = FakeRedisClient()
        patch_get_redis(monkeypatch, client)
        async with rs._try_redis("op") as r:
            assert r is client

    @pytest.mark.asyncio
    async def test_connect_failure_yields_none(self, monkeypatch):
        patch_get_redis(monkeypatch, ConnectionError("redis down"))
        async with rs._try_redis("op") as r:
            assert r is None  # 调用方据此短路，不应外抛异常

    @pytest.mark.asyncio
    async def test_body_exception_is_suppressed(self, monkeypatch):
        client = FakeRedisClient(raise_on="get")
        patch_get_redis(monkeypatch, client)
        # body 内 get 抛错，_try_redis 应吞掉，不向外传播
        async with rs._try_redis("op") as r:
            await r.get("k")  # 这里抛 ConnectionError，但被 _try_redis 捕获
        # 能执行到这里即说明异常被抑制（单 yield 结构正确）

    @pytest.mark.asyncio
    async def test_single_yield_no_runtime_error(self, monkeypatch):
        """回归保护：连接成功后 body 抛错，生成器不得出现双 yield。"""
        client = FakeRedisClient(raise_on="get")
        patch_get_redis(monkeypatch, client)
        try:
            async with rs._try_redis("op") as r:
                await r.get("k")
        except RuntimeError as exc:  # pragma: no cover
            pytest.fail(f"双 yield 回归：{exc}")


# ---------------------------------------------------------------------------
# 2. 缓存助手 — None 客户端短路
# ---------------------------------------------------------------------------

class TestNoneClientShortCircuit:
    @pytest.mark.asyncio
    async def test_get_ddls_returns_none_when_redis_down(self, monkeypatch):
        patch_get_redis(monkeypatch, ConnectionError("down"))
        assert await rs.get_cached_ddls() is None

    @pytest.mark.asyncio
    async def test_set_ddls_noop_when_redis_down(self, monkeypatch):
        patch_get_redis(monkeypatch, ConnectionError("down"))
        await rs.set_cached_ddls({"t": "CREATE TABLE t(id int)"})  # 不应抛错

    @pytest.mark.asyncio
    async def test_get_context_returns_none_when_redis_down(self, monkeypatch):
        patch_get_redis(monkeypatch, ConnectionError("down"))
        assert await rs.get_cached_context("s1") is None

    @pytest.mark.asyncio
    async def test_get_query_result_returns_none_when_redis_down(self, monkeypatch):
        patch_get_redis(monkeypatch, ConnectionError("down"))
        assert await rs.get_cached_query_result("SELECT 1") is None

    @pytest.mark.asyncio
    async def test_get_ddls_returns_none_on_body_error(self, monkeypatch):
        client = FakeRedisClient(raise_on="get")
        patch_get_redis(monkeypatch, client)
        assert await rs.get_cached_ddls() is None  # body 抛错被吞，返回 None


# ---------------------------------------------------------------------------
# 3. TTL 行为
# ---------------------------------------------------------------------------

class TestTTLBehavior:
    @pytest.mark.asyncio
    async def test_set_ddls_default_ttl_from_settings(self, monkeypatch):
        client = FakeRedisClient()
        patch_get_redis(monkeypatch, client)
        settings = rs.get_settings()
        await rs.set_cached_ddls({"t": "ddl"})
        assert client.setex_calls[0][1] == settings.redis_ttl_ddl

    @pytest.mark.asyncio
    async def test_set_ddls_explicit_ttl_overrides(self, monkeypatch):
        client = FakeRedisClient()
        patch_get_redis(monkeypatch, client)
        await rs.set_cached_ddls({"t": "ddl"}, ttl=42)
        assert client.setex_calls[0][1] == 42

    @pytest.mark.asyncio
    async def test_set_context_default_ttl_from_settings(self, monkeypatch):
        client = FakeRedisClient()
        patch_get_redis(monkeypatch, client)
        settings = rs.get_settings()
        await rs.set_cached_context("s1", [{"role": "user", "content": "hi"}])
        assert client.setex_calls[0][1] == settings.redis_ttl_context

    @pytest.mark.asyncio
    async def test_set_query_result_default_ttl(self, monkeypatch):
        client = FakeRedisClient()
        patch_get_redis(monkeypatch, client)
        await rs.set_cached_query_result("SELECT 1", ["c"], [[1]])
        assert client.setex_calls[0][1] == rs.NL2SQL_DEFAULT_TTL == 300


# ---------------------------------------------------------------------------
# 4. 序列化与键
# ---------------------------------------------------------------------------

class TestSerializationAndKeys:
    @pytest.mark.asyncio
    async def test_ddls_roundtrip_json(self, monkeypatch):
        payload = {"dwm.t": "CREATE TABLE dwm.t(id int)"}
        client = FakeRedisClient(get_result=json.dumps(payload))
        patch_get_redis(monkeypatch, client)
        assert await rs.get_cached_ddls() == payload

    @pytest.mark.asyncio
    async def test_context_key_includes_session_id(self, monkeypatch):
        client = FakeRedisClient(get_result=None)
        patch_get_redis(monkeypatch, client)
        await rs.get_cached_context("sess-xyz")
        assert "sess-xyz" in client.get_calls[0]

    def test_sql_cache_key_normalized(self):
        # 大小写 + 首尾空白归一化，保证同样查询命中同一缓存键
        k1 = rs._sql_cache_key("SELECT user_id FROM dwm.t")
        k2 = rs._sql_cache_key("  select USER_ID from dwm.t  ")
        assert k1 == k2

    def test_sql_cache_key_differs_for_different_sql(self):
        assert rs._sql_cache_key("SELECT 1") != rs._sql_cache_key("SELECT 2")

    @pytest.mark.asyncio
    async def test_query_result_roundtrip(self, monkeypatch):
        stored = json.dumps({"columns": ["c"], "rows": [[1]]})
        client = FakeRedisClient(get_result=stored)
        patch_get_redis(monkeypatch, client)
        result = await rs.get_cached_query_result("SELECT 1")
        assert result == {"columns": ["c"], "rows": [[1]]}
