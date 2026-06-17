#!/usr/bin/env python3
"""
Qdrant HTTP 服务器 — 使用本地存储运行 Qdrant

这个脚本启动一个简单的 FastAPI 服务器，作为本地 Qdrant 文件存储的 HTTP 代理。
让 AsyncQdrantClient 可以通过 HTTP 与本地 Qdrant 通信。

Usage:
    python scripts/qdrant_http_server.py
    # 访问: http://localhost:6333
"""
import logging
import os
import sys
from pathlib import Path
from contextlib import asynccontextmanager

# 添加项目根到 path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from fastapi import FastAPI, HTTPException
from fastapi.responses import JSONResponse
from qdrant_client import QdrantClient
from qdrant_client.models import Distance, VectorParams
import uvicorn

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

# 全局 Qdrant 客户端
qdrant_client: QdrantClient = None
DATA_DIR: Path = None


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Initialize and cleanup Qdrant client."""
    global qdrant_client, DATA_DIR

    logger.info("🚀 启动 Qdrant HTTP 服务器...")

    # 数据目录
    DATA_DIR = Path(os.getcwd()) / "data" / "qdrant"
    DATA_DIR.mkdir(parents=True, exist_ok=True)

    logger.info(f"📂 本地存储: {DATA_DIR}")

    # 初始化客户端
    qdrant_client = QdrantClient(path=str(DATA_DIR), prefer_grpc=False)

    # 确保集合存在
    try:
        qdrant_client.get_collection("user_memories")
        logger.info("✅ 集合已存在: user_memories")
    except Exception:
        logger.info("📦 创建集合: user_memories...")
        qdrant_client.create_collection(
            collection_name="user_memories",
            vectors_config=VectorParams(size=1536, distance=Distance.COSINE),
        )
        logger.info("✅ 集合创建完成")

    logger.info("")
    logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    logger.info("✅ Qdrant HTTP 服务启动")
    logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    logger.info("")
    logger.info("🌐 HTTP API: http://localhost:6333")
    logger.info("📂 本地数据: %s" % DATA_DIR)
    logger.info("")

    yield  # 应用运行

    logger.info("关闭 Qdrant 服务器...")


app = FastAPI(
    title="Qdrant HTTP Server",
    description="本地 Qdrant 文件存储的 HTTP 代理",
    lifespan=lifespan,
)


@app.get("/health")
async def health():
    """Health check."""
    return {
        "status": "ok",
        "mode": "local",
        "collections": [c.name for c in qdrant_client.get_collections().collections],
    }


@app.get("/collections")
async def get_collections():
    """List all collections."""
    try:
        collections = qdrant_client.get_collections()
        return {
            "collections": [
                {
                    "name": c.name,
                    "vectors_count": c.vectors_count,
                }
                for c in collections.collections
            ]
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/collections/{collection_name}/points/search")
async def search_points(collection_name: str, request_data: dict):
    """Search for similar vectors."""
    try:
        result = qdrant_client.search(
            collection_name=collection_name,
            query_vector=request_data.get("vector", []),
            limit=request_data.get("limit", 10),
            query_filter=request_data.get("filter"),
            with_payload=request_data.get("with_payload", True),
        )
        return {
            "result": [
                {
                    "id": r.id,
                    "score": r.score,
                    "payload": r.payload,
                }
                for r in result
            ]
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.put("/collections/{collection_name}/points")
async def upsert_points(collection_name: str, request_data: dict):
    """Upsert points."""
    try:
        points = request_data.get("points", [])
        qdrant_client.upsert(
            collection_name=collection_name,
            points=points,
        )
        return {"status": "ok"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.delete("/collections/{collection_name}/points")
async def delete_points(collection_name: str, request_data: dict):
    """Delete points."""
    try:
        points_selector = request_data.get("points_selector")
        qdrant_client.delete(
            collection_name=collection_name,
            points_selector=points_selector,
        )
        return {"status": "ok"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


if __name__ == "__main__":
    uvicorn.run(
        app,
        host="0.0.0.0",
        port=6333,
        log_level="info",
    )
