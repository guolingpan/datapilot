"""
Qdrant 客户端工厂 — 支持本地和远程模式

根据配置选择：
- local: AsyncQdrantClient(path=...) — 本地文件存储，单例，无需启动独立服务
- server: AsyncQdrantClient(host=..., port=...) — 远程 Qdrant 服务

重要：本地模式下同一进程只能持有一个 Qdrant 文件锁，
所有组件必须通过 get_qdrant_client() 拿到同一个单例实例。
"""
from __future__ import annotations

import logging
from typing import Optional

from qdrant_client import AsyncQdrantClient
from backend.config import get_settings

logger = logging.getLogger(__name__)

# 进程级单例 — 保证本地模式文件锁只被持有一次
_client: Optional[AsyncQdrantClient] = None


def get_qdrant_client() -> Optional[AsyncQdrantClient]:
    """返回全局单例 Qdrant 客户端（可能为 None，若初始化尚未完成）。"""
    return _client


async def init_qdrant_client() -> AsyncQdrantClient:
    """
    创建并缓存全局 Qdrant 客户端（在 main.py lifespan 中调用一次）。
    本地模式: AsyncQdrantClient(path=...)
    远程模式: AsyncQdrantClient(host=..., port=...)
    """
    global _client
    settings = get_settings()

    if settings.qdrant_mode == "local":
        logger.debug(f"📂 Using local Qdrant: {settings.qdrant_local_path}")
        _client = AsyncQdrantClient(path=settings.qdrant_local_path)
    else:
        logger.debug(f"🌐 Using remote Qdrant: {settings.qdrant_host}:{settings.qdrant_port}")
        _client = AsyncQdrantClient(
            host=settings.qdrant_host,
            port=settings.qdrant_port,
            timeout=30.0,
        )
    return _client


async def ensure_collection() -> None:
    """确保 user_memories collection 存在，不存在则创建。"""
    from qdrant_client.models import Distance, VectorParams
    settings = get_settings()
    client = get_qdrant_client()
    if client is None:
        logger.warning("ensure_collection: Qdrant client not initialized yet")
        return
    try:
        existing = await client.get_collections()
        names = [c.name for c in existing.collections]
        if settings.qdrant_collection not in names:
            await client.create_collection(
                collection_name=settings.qdrant_collection,
                vectors_config=VectorParams(
                    size=settings.qdrant_vector_size,
                    distance=Distance.COSINE,
                ),
            )
            logger.info(f"✅ Qdrant collection '{settings.qdrant_collection}' created")
        else:
            logger.info(f"Qdrant collection '{settings.qdrant_collection}' already exists")
    except Exception as e:
        logger.warning(f"ensure_collection failed (non-critical): {e}")


async def check_qdrant_health() -> dict:
    """检查 Qdrant 连接健康状态（使用已有单例，不创建新连接）。"""
    settings = get_settings()
    client = get_qdrant_client()
    try:
        if client is None:
            # 首次健康检查时初始化客户端
            client = await init_qdrant_client()
        collections = await client.get_collections()
        return {
            "status": "ok",
            "mode": settings.qdrant_mode,
            "collections": len(collections.collections),
        }
    except Exception as e:
        logger.error(f"Qdrant health check failed: {e}")
        return {
            "status": "error",
            "message": str(e),
        }
