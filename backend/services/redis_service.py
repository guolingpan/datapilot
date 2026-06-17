"""
Redis caching service for NL2SQL system.

Handles:
1. DDL caching (离线模式下 DDL 文件加载后存 Redis)
2. Session context caching (避免每次查数据库)
3. Global Redis client management
"""
from __future__ import annotations

import json
import logging
from typing import Any, Optional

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
        await _redis_client.close()
        _redis_client = None
        logger.info("Redis connection closed")


# ── DDL Caching ───────────────────────────────────────────────────────────

async def get_cached_ddls() -> Optional[dict]:
    """
    Get cached DDL map from Redis.

    Returns:
        dict of {table_name: ddl_sql} or None if not cached
    """
    try:
        redis_client = await get_redis()
        cached = await redis_client.get(CACHE_KEY_DDL)
        if cached:
            return json.loads(cached)
    except Exception as exc:
        logger.warning("Failed to get cached DDLs: %s", exc)
    return None


async def set_cached_ddls(ddl_map: dict, ttl: Optional[int] = None) -> None:
    """
    Cache DDL map in Redis.

    Args:
        ddl_map: Dictionary of {table_name: ddl_sql}
        ttl: Time to live in seconds (default from settings.redis_ttl_ddl)
    """
    try:
        redis_client = await get_redis()
        settings = get_settings()
        ttl = ttl or settings.redis_ttl_ddl
        await redis_client.setex(CACHE_KEY_DDL, ttl, json.dumps(ddl_map))
        logger.info("Cached %d DDLs in Redis (TTL=%ds)", len(ddl_map), ttl)
    except Exception as exc:
        logger.warning("Failed to set cached DDLs: %s", exc)


async def invalidate_ddl_cache() -> None:
    """Clear DDL cache (call when DDL file is updated)."""
    try:
        redis_client = await get_redis()
        await redis_client.delete(CACHE_KEY_DDL)
        logger.info("Invalidated DDL cache")
    except Exception as exc:
        logger.warning("Failed to invalidate DDL cache: %s", exc)


# ── Session Context Caching ────────────────────────────────────────────────

async def get_cached_context(session_id: str) -> Optional[list]:
    """
    Get cached session context messages from Redis.

    Args:
        session_id: Session ID

    Returns:
        List of message dicts or None if not cached
    """
    try:
        redis_client = await get_redis()
        cache_key = CACHE_KEY_CONTEXT.format(session_id=session_id)
        cached = await redis_client.get(cache_key)
        if cached:
            return json.loads(cached)
    except Exception as exc:
        logger.warning("Failed to get cached context for %s: %s", session_id, exc)
    return None


async def set_cached_context(session_id: str, messages: list, ttl: Optional[int] = None) -> None:
    """
    Cache session context messages in Redis.

    Args:
        session_id: Session ID
        messages: List of message dicts to cache
        ttl: Time to live in seconds (default from settings.redis_ttl_context)
    """
    try:
        redis_client = await get_redis()
        settings = get_settings()
        ttl = ttl or settings.redis_ttl_context
        cache_key = CACHE_KEY_CONTEXT.format(session_id=session_id)
        await redis_client.setex(cache_key, ttl, json.dumps(messages))
    except Exception as exc:
        logger.warning("Failed to set cached context for %s: %s", session_id, exc)


async def invalidate_context(session_id: str) -> None:
    """
    Clear session context cache (call when new message is added).

    Args:
        session_id: Session ID
    """
    try:
        redis_client = await get_redis()
        cache_key = CACHE_KEY_CONTEXT.format(session_id=session_id)
        await redis_client.delete(cache_key)
    except Exception as exc:
        logger.warning("Failed to invalidate context for %s: %s", session_id, exc)


# ── NL2SQL Query Result Caching ───────────────────────────────────────────────

CACHE_KEY_NL2SQL = "nl2sql:query:{sql_hash}"
NL2SQL_DEFAULT_TTL = 300  # 5 minutes


def _sql_cache_key(sql: str) -> str:
    import hashlib
    h = hashlib.sha256(sql.strip().lower().encode()).hexdigest()[:16]
    return CACHE_KEY_NL2SQL.format(sql_hash=h)


async def get_cached_query_result(sql: str) -> Optional[dict]:
    """Return cached (columns, rows) for the given SQL, or None on miss."""
    try:
        redis_client = await get_redis()
        raw = await redis_client.get(_sql_cache_key(sql))
        if raw:
            return json.loads(raw)
    except Exception as exc:
        logger.debug("NL2SQL cache get failed (non-critical): %s", exc)
    return None


async def set_cached_query_result(
    sql: str,
    columns: list,
    rows: list,
    ttl: int = NL2SQL_DEFAULT_TTL,
) -> None:
    """Cache query result for the given SQL."""
    try:
        redis_client = await get_redis()
        payload = json.dumps({"columns": columns, "rows": rows})
        await redis_client.setex(_sql_cache_key(sql), ttl, payload)
    except Exception as exc:
        logger.debug("NL2SQL cache set failed (non-critical): %s", exc)
