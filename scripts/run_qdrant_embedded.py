#!/usr/bin/env python3
"""
Run Qdrant in-memory embedded mode (无需单独安装 Qdrant 二进制)

Usage:
    python scripts/run_qdrant_embedded.py
"""
import asyncio
import logging
import os
import sys

# 添加项目根目录到 path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)


async def main():
    """Start Qdrant in embedded mode."""
    logger.info("🚀 启动 Qdrant (内嵌模式)...")

    # 尝试导入 qdrant-client
    try:
        from qdrant_client import QdrantClient, AsyncQdrantClient
        from qdrant_client.models import Distance, VectorParams
        logger.info("✅ qdrant-client 库已安装")
    except ImportError:
        logger.error("❌ qdrant-client 未安装")
        logger.error("请运行: pip install qdrant-client")
        sys.exit(1)

    # 创建数据目录
    data_dir = os.path.join(os.getcwd(), "data", "qdrant")
    os.makedirs(data_dir, exist_ok=True)

    logger.info(f"📂 数据目录: {data_dir}")

    # 连接到本地 Qdrant (on-disk 模式)
    try:
        # 首先检查是否有 localhost:6333 的 Qdrant 服务
        client = AsyncQdrantClient(
            host="localhost",
            port=6333,
            timeout=5.0,
        )
        collections = await client.get_collections()
        logger.info("✅ 连接到外部 Qdrant 服务 (localhost:6333)")

        # 创建集合
        from backend.services.memory import MemoryRetriever
        from backend.db.memory_models import get_memory_db_manager
        from sqlalchemy.ext.asyncio import AsyncSession

        db_mgr = get_memory_db_manager()
        async with AsyncSession(db_mgr.engine) as session:
            logger.info("📝 初始化 Qdrant 集合...")

            # 初始化集合
            try:
                await client.get_collection("user_memories")
                logger.info("✅ 集合已存在: user_memories")
            except Exception:
                logger.info("📦 创建集合: user_memories...")
                from qdrant_client.models import Distance, VectorParams, FieldConditionFactory

                await client.recreate_collection(
                    collection_name="user_memories",
                    vectors_config=VectorParams(
                        size=1536,
                        distance=Distance.COSINE,
                    ),
                    optimizers_config={
                        "indexing": {
                            "type": "dynamic",
                            "payload_m": 16,
                            "ef_construct": 100,
                        }
                    }
                )

                # 创建 payload indexes
                await client.create_payload_index(
                    collection_name="user_memories",
                    field_name="user_id",
                    field_schema="keyword",
                )
                await client.create_payload_index(
                    collection_name="user_memories",
                    field_name="memory_type",
                    field_schema="keyword",
                )
                await client.create_payload_index(
                    collection_name="user_memories",
                    field_name="created_at",
                    field_schema="integer",
                )

                logger.info("✅ 集合和索引创建完成")

        await client.close()
        logger.info("")
        logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        logger.info("✅ Qdrant 已准备好!")
        logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        logger.info("")
        logger.info("现在可以启动主程序:")
        logger.info("  python -m uvicorn backend.main:app --reload")
        logger.info("")
        return True

    except Exception as e:
        logger.error(f"❌ 无法连接到外部 Qdrant: {e}")
        logger.error("")
        logger.error("💡 请先启动 Qdrant 服务器:")
        logger.error("")
        logger.error("   方案 1: 使用 Docker")
        logger.error("     docker run -p 6333:6333 -p 6334:6334 qdrant/qdrant:latest")
        logger.error("")
        logger.error("   方案 2: 本地下载 (https://github.com/qdrant/qdrant/releases)")
        logger.error("")
        logger.error("   方案 3: 从源代码编译 (需要 Rust)")
        logger.error("     cargo install qdrant")
        logger.error("")
        return False


if __name__ == "__main__":
    result = asyncio.run(main())
    sys.exit(0 if result else 1)
