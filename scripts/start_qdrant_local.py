#!/usr/bin/env python3
"""
启动本地 Qdrant 服务 (使用 Python 库的本地存储模式)

这个方案不需要下载二进制，直接用 pip 安装的 qdrant-client 来启动本地 Qdrant 实例。

Usage:
    python scripts/start_qdrant_local.py
"""
import logging
import os
import sys
import asyncio
from pathlib import Path

# 配置日志
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
)
logger = logging.getLogger(__name__)

# 添加项目根到 path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


async def main():
    """Start Qdrant locally using Python client."""

    logger.info("")
    logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    logger.info("  🚀 启动 Qdrant 本地服务")
    logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    logger.info("")

    try:
        from qdrant_client import QdrantClient
        from qdrant_client.models import Distance, VectorParams

        # 数据目录
        data_dir = Path(os.getcwd()) / "data" / "qdrant"
        data_dir.mkdir(parents=True, exist_ok=True)

        logger.info(f"📂 本地存储目录: {data_dir}")
        logger.info("")

        # 创建本地 Qdrant 客户端（文件存储模式）
        logger.info("📝 初始化 Qdrant 本地存储...")
        client = QdrantClient(
            path=str(data_dir),
            prefer_grpc=False,
        )

        logger.info("✅ Qdrant 客户端已创建")
        logger.info("")

        # 检查或创建集合
        try:
            collection_info = client.get_collection("user_memories")
            logger.info("✅ 集合已存在: user_memories")
            logger.info(f"   - 向量大小: {collection_info.config.params.vectors.size}")
            logger.info(f"   - 距离指标: {collection_info.config.params.vectors.distance}")
        except Exception:
            logger.info("📦 创建新集合: user_memories...")

            # 创建集合
            client.recreate_collection(
                collection_name="user_memories",
                vectors_config=VectorParams(
                    size=1536,
                    distance=Distance.COSINE,
                ),
            )

            # 创建 payload 索引
            client.create_payload_index(
                collection_name="user_memories",
                field_name="user_id",
                field_schema="keyword",
            )
            client.create_payload_index(
                collection_name="user_memories",
                field_name="memory_type",
                field_schema="keyword",
            )
            client.create_payload_index(
                collection_name="user_memories",
                field_name="created_at",
                field_schema="integer",
            )

            logger.info("✅ 集合和索引创建完成")
            logger.info("")

        logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        logger.info("✅ Qdrant 服务已启动!")
        logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        logger.info("")
        logger.info("📍 访问方式:")
        logger.info("   - 本地文件: %s" % data_dir)
        logger.info("   - Python 客户端: QdrantClient(path='%s')" % data_dir)
        logger.info("")
        logger.info("🔄 启动主应用程序:")
        logger.info("")
        logger.info("   python -m uvicorn backend.main:app --reload")
        logger.info("")

        # 如果配置了 HTTP 服务，可以启动（但这里用本地文件模式就够了）
        logger.info("💡 提示：使用本地文件存储模式，数据持久化在:")
        logger.info("   %s" % data_dir)
        logger.info("")

        # 测试连接
        collections = client.get_collections()
        logger.info("📊 现有集合: %d 个" % len(collections.collections))
        for col in collections.collections:
            logger.info("   - %s" % col.name)
        logger.info("")

        logger.info("✅ 所有准备就绪！")

    except Exception as e:
        logger.error(f"❌ 错误: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)


if __name__ == "__main__":
    asyncio.run(main())
