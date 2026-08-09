"""
Redis caching service for NL2SQL system.

Handles:
1. DDL caching (离线模式下 DDL 文件加载后存 Redis)
2. Session context caching (避免每次查数据库)
3. Global Redis client management
"""
from __future__ import annotations

import functools
import json
import logging
from typing import Any, Callable, Optional

import redis.asyncio

from backend.config import get_settings

logger = logging.getLogger(__name__)

# Cache key prefixes
CACHE_KEY_DDL = "nl2sql:ddl:all"  # All DDL as JSON
CACHE_KEY_CONTEXT = "nl2sql:context:{session_id}"  # Session context messages


_redis_client: Optional[redis.asyncio.Redis] = None


async def get_redis() -> redis.asyncio.Redis:
    """Get or create the global Redis client (async)."""
    global _redis_client
    if _redis_client is None:
        settings = get_settings()
        _redis_client = redis.asyncio.Redis(
            host=settings.redis_host,
            port=settings.redis_port,
            password=settings.redis_password if settings.redis_password else None,
            db=settings.redis_db,
            decode_responses=True,
            socket_connect_timeout=5,
            socket_keepalive=True,
            max_connections=settings.redis_max_connections,
        )
        # Test connection
        try:
            await _redis_client.ping()
            logger.info("Redis connected at %s:%d", settings.redis_host, settings.redis_port)
        except Exception as exc:
            logger.warning("Redis connection failed: %s", exc)
            _redis_client = None
            raise
    return _redis_client


async def close_redis() -> None:
    """Close the global Redis connection."""
    global _redis_client
    if _redis_client:
        await _redis_client.aclose()
        _redis_client = None
        logger.info("Redis connection closed")


# ── Helper ────────────────────────────────────────────────────────────────

from contextlib import asynccontextmanager

@asynccontextmanager
async def _try_redis(op_label: str, log_level: int = logging.WARNING):
    """
    Yield the Redis client; on any error, log at *log_level* and suppress.
    If the client cannot be obtained, yields None so callers can short-circuit.

    Eliminates the repeated try/except boilerplate across cache helpers.

    NOTE: exactly one ``yield`` is executed per call. Connection errors are
    handled before the yield; errors raised by the caller's ``with`` body are
    caught as they propagate back through the single yield.
    """
    try:
        client = await get_redis()
    except Exception as exc:
        logger.log(log_level, "Redis connect %s (non-critical): %s", op_label, exc)
        client = None
    try:
        yield client
    except Exception as exc:
        logger.log(log_level, "Redis %s (non-critical): %s", op_label, exc)


# ── DDL Caching ───────────────────────────────────────────────────────────

async def get_cached_ddls() -> Optional[dict]:
    """
    Get cached DDL map from Redis.

    Returns:
        dict of {table_name: ddl_sql} or None if not cached
    """
    async with _try_redis("get DDL cache", logging.WARNING) as r:
        if r is None:
            return None
        cached = await r.get(CACHE_KEY_DDL)
        return json.loads(cached) if cached else None


async def set_cached_ddls(ddl_map: dict, ttl: Optional[int] = None) -> None:
    """
    Cache DDL map in Redis.

    Args:
        ddl_map: Dictionary of {table_name: ddl_sql}
        ttl: Time to live in seconds (default from settings.redis_ttl_ddl)
    """
    settings = get_settings()
    ttl = ttl or settings.redis_ttl_ddl
    async with _try_redis("set DDL cache") as r:
        if r is None:
            return
        await r.setex(CACHE_KEY_DDL, ttl, json.dumps(ddl_map))
        logger.info("Cached %d DDLs in Redis (TTL=%ds)", len(ddl_map), ttl)


async def invalidate_ddl_cache() -> None:
    """Clear DDL cache (call when DDL file is updated)."""
    async with _try_redis("invalidate DDL cache") as r:
        if r is None:
            return
        await r.delete(CACHE_KEY_DDL)
        logger.info("Invalidated DDL cache")


# ── Session Context Caching ────────────────────────────────────────────────

async def get_cached_context(session_id: str) -> Optional[list]:
    """
    Get cached session context messages from Redis.

    Args:
        session_id: Session ID

    Returns:
        List of message dicts or None if not cached
    """
    async with _try_redis(f"get context[{session_id}]", logging.WARNING) as r:
        if r is None:
            return None
        cache_key = CACHE_KEY_CONTEXT.format(session_id=session_id)
        cached = await r.get(cache_key)
        return json.loads(cached) if cached else None


async def set_cached_context(session_id: str, messages: list, ttl: Optional[int] = None) -> None:
    """
    Cache session context messages in Redis.

    Args:
        session_id: Session ID
        messages: List of message dicts to cache
        ttl: Time to live in seconds (default from settings.redis_ttl_context)
    """
    settings = get_settings()
    ttl = ttl or settings.redis_ttl_context
    cache_key = CACHE_KEY_CONTEXT.format(session_id=session_id)
    async with _try_redis(f"set context[{session_id}]") as r:
        if r is None:
            return
        await r.setex(cache_key, ttl, json.dumps(messages))


async def invalidate_context(session_id: str) -> None:
    """
    Clear session context cache (call when new message is added).

    Args:
        session_id: Session ID
    """
    cache_key = CACHE_KEY_CONTEXT.format(session_id=session_id)
    async with _try_redis(f"invalidate context[{session_id}]") as r:
        if r is None:
            return
        await r.delete(cache_key)


# ── NL2SQL Query Result Caching ───────────────────────────────────────────────

CACHE_KEY_NL2SQL = "nl2sql:query:{sql_hash}"
NL2SQL_DEFAULT_TTL = 300  # 5 minutes


def _sql_cache_key(sql: str) -> str:
    import hashlib
    h = hashlib.sha256(sql.strip().lower().encode()).hexdigest()[:16]
    return CACHE_KEY_NL2SQL.format(sql_hash=h)


async def get_cached_query_result(sql: str) -> Optional[dict]:
    """Return cached (columns, rows) for the given SQL, or None on miss."""
    async with _try_redis("NL2SQL cache get", logging.DEBUG) as r:
        if r is None:
            return None
        raw = await r.get(_sql_cache_key(sql))
        return json.loads(raw) if raw else None


async def set_cached_query_result(
    sql: str,
    columns: list,
    rows: list,
    ttl: int = NL2SQL_DEFAULT_TTL,
) -> None:
    """Cache query result for the given SQL."""
    async with _try_redis("NL2SQL cache set", logging.DEBUG) as r:
        if r is None:
            return
        payload = json.dumps({"columns": columns, "rows": rows})
        await r.setex(_sql_cache_key(sql), ttl, payload)
