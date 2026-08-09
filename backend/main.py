"""
数仓助手 — FastAPI Application Entry Point

Run:
    conda create -n datapilot python=3.11 -y
    conda activate datapilot
    python -m uvicorn backend.main:app --reload --host 0.0.0.0 --port 8000

Or use the helper script:
    ./start.sh
"""
from __future__ import annotations

import logging
import os
import sys

# Ensure the project root is in sys.path when run as module
_project_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if _project_root not in sys.path:
    sys.path.insert(0, _project_root)

from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from backend.api import chat, lineage, sessions, overview as overview_api
from backend.api import agent_memory
from backend.api import learn
from backend.api import auth
from backend.api import admin
from backend.api import context as context_api
from backend.config import get_settings
from backend.core.logging_config import setup_logging, RequestIdMiddleware
from backend.db.session_store import get_session_store
from backend.services.vanna_service import get_vanna_service
from backend.services.redis_service import get_redis, close_redis

setup_logging(level=get_settings().log_level, fmt=get_settings().log_format)
logger = logging.getLogger(__name__)

# Reusable AsyncOpenAI client for /health/llm (lazily initialized)
_health_llm_client = None


# ── Lifespan ─────────────────────────────────────────────────────────────────

@asynccontextmanager
async def lifespan(app: FastAPI):
    """Startup / shutdown lifecycle."""
    settings = get_settings()

    # Init session store (creates SQLite or MySQL tables if needed)
    store = get_session_store()
    await store.init()
    logger.info("Session store initialized")

    # Init User database (creates users / user_sessions tables)
    try:
        from backend.db.user_store import get_user_db
        user_db = get_user_db()
        await user_db.initialize()
        logger.info("User database initialized")
    except Exception as exc:
        logger.warning("User database initialization failed (non-critical): %s", exc)

    # Init lineage store (creates lineage_nodes / lineage_edges tables)
    try:
        from backend.db.lineage_store import get_lineage_store
        lineage_store = get_lineage_store()
        await lineage_store.init()
        logger.info("Lineage store initialized")
    except Exception as exc:
        logger.warning("Lineage store initialization failed (non-critical): %s", exc)

    # Init Redis connection
    try:
        await get_redis()
        logger.info("Redis connection established")
    except Exception as exc:
        logger.warning("Redis connection failed (non-critical): %s", exc)

    # Init Vanna (lazy — only warms up ChromaDB connection)
    vanna = get_vanna_service()
    await vanna.initialize()
    logger.info("Vanna/LLM service initialized")

    # Init Memory Database (MySQL for memory system)
    try:
        from backend.db.memory_models import get_memory_db_manager
        memory_db_mgr = get_memory_db_manager()
        await memory_db_mgr.initialize()
        logger.info("Memory database initialized")
    except Exception as exc:
        logger.warning("Memory database initialization failed (non-critical): %s", exc)

    # Init Qdrant for memory vectors
    try:
        from backend.services.qdrant_service import check_qdrant_health, ensure_collection
        health = await check_qdrant_health()
        if health["status"] == "ok":
            logger.info(f"✅ Qdrant connected ({health.get('mode', 'unknown')} mode)")
            await ensure_collection()
        else:
            logger.warning(f"⚠️  Qdrant health check failed: {health.get('message', 'unknown error')}")
    except Exception as exc:
        logger.warning(
            "Qdrant initialization failed (memory system unavailable): %s",
            exc
        )

    # Init Memory TTL Manager with scheduler
    try:
        from sqlalchemy.ext.asyncio import AsyncSession
        from backend.db.memory_models import get_memory_db_manager
        from backend.db.user_store import cleanup_expired_sessions
        from backend.services.memory import MemoryTTLManager
        from apscheduler.triggers.cron import CronTrigger

        memory_db_mgr = get_memory_db_manager()
        async with AsyncSession(memory_db_mgr.engine) as session:
            ttl_mgr = MemoryTTLManager(session)
            await ttl_mgr.initialize_scheduler(hour=2, minute=0)
            async def _cleanup_user_sessions() -> None:
                async with get_user_db().get_session() as user_session:
                    deleted = await cleanup_expired_sessions(user_session)
                    logger.info("Expired refresh sessions cleaned: %d", deleted)

            ttl_mgr.scheduler.add_job(
                _cleanup_user_sessions,
                trigger=CronTrigger(hour=2, minute=30),
                id="refresh_session_cleanup",
                name="Refresh Session Cleanup",
                replace_existing=True,
            )
            await ttl_mgr.start_scheduler()
            app.state.memory_ttl_manager = ttl_mgr
            logger.info("Memory TTL scheduler started (cleanup at 02:00)")
    except Exception as exc:
        logger.warning("Memory TTL scheduler initialization failed (non-critical): %s", exc)

    logger.info("🚀 %s v%s started", settings.app_title, settings.app_version)

    yield  # ← application runs here

    logger.info("Shutting down...")

    # Stop memory TTL scheduler
    try:
        from backend.services.memory import MemoryTTLManager
        ttl_mgr = getattr(app.state, "memory_ttl_manager", None)
        if ttl_mgr is not None:
            await ttl_mgr.shutdown_scheduler()
            logger.info("Memory TTL scheduler stopped")
    except Exception as exc:
        logger.warning("Error stopping memory TTL scheduler: %s", exc)

    # Close Qdrant client
    try:
        from backend.services.qdrant_service import get_qdrant_client
        qdrant_client = get_qdrant_client()
        if qdrant_client is not None:
            await qdrant_client.close()
            logger.info("Qdrant client closed")
    except Exception as exc:
        logger.warning("Error closing Qdrant client: %s", exc)

    # Close memory DB engine
    try:
        from backend.db.memory_models import get_memory_db_manager
        memory_db_mgr = get_memory_db_manager()
        if memory_db_mgr.engine is not None:
            await memory_db_mgr.engine.dispose()
            logger.info("Memory DB engine closed")
    except Exception as exc:
        logger.warning("Error closing memory DB: %s", exc)

    # Close Neo4j driver (via lineage store)
    try:
        from backend.db.lineage_store import get_lineage_store
        lineage_store = get_lineage_store()
        await lineage_store.close()
        logger.info("Neo4j driver closed")
    except Exception as exc:
        logger.warning("Error closing Neo4j driver: %s", exc)

    # Close LLM health client
    global _health_llm_client
    if _health_llm_client is not None:
        await _health_llm_client.close()
        _health_llm_client = None
        logger.info("LLM health client closed")

    await close_redis()


# ── Application ───────────────────────────────────────────────────────────────

settings = get_settings()

app = FastAPI(
    title=settings.app_title,
    version=settings.app_version,
    description=(
        "数仓助手后端 API。\n\n"
        "- **POST /api/chat/stream** — SSE 流式对话\n"
        "- **GET/POST /api/sessions** — 会话管理\n"
        "- **GET /api/lineage/table/{name}** — 表血缘查询\n"
        "- **GET /health** — 服务健康检查\n"
    ),
    lifespan=lifespan,
)

# ── CORS ─────────────────────────────────────────────────────────────────────

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Request-ID：每个请求注入 X-Request-ID，贯穿全链路日志
app.add_middleware(RequestIdMiddleware)

# ── Routers ───────────────────────────────────────────────────────────────────

app.include_router(auth.router)
app.include_router(admin.router)
app.include_router(chat.router)
app.include_router(sessions.router)
app.include_router(lineage.router)
app.include_router(overview_api.router)
app.include_router(agent_memory.router)
app.include_router(learn.router)
app.include_router(context_api.router)


# ── Health & Info endpoints ───────────────────────────────────────────────────

@app.get("/health", tags=["system"])
async def health():
    """Basic liveness probe."""
    return {"status": "ok", "version": settings.app_version}


@app.get("/health/db", tags=["system"])
async def health_db():
    """StarRocks connectivity check (or offline mode status)."""
    settings = get_settings()

    # 离线模式：不检查数据库连接，直接返回离线状态
    if settings.starrocks_offline_mode:
        return JSONResponse(
            content={
                "status": "offline",
                "message": "StarRocks 离线模式已启用，不连接数据库。SQL 将进行语法检查但不执行。",
            },
            status_code=200,
        )

    # 在线模式：检查 StarRocks 连接
    from backend.db.starrocks import get_starrocks
    sr = get_starrocks()
    result = await sr.test_connection()
    status_code = 200 if result["status"] == "ok" else 503
    return JSONResponse(content=result, status_code=status_code)


@app.get("/health/llm", tags=["system"])
async def health_llm():
    """Quick LLM connectivity check (sends a minimal prompt)."""
    from openai import AsyncOpenAI
    global _health_llm_client
    if _health_llm_client is None:
        _health_llm_client = AsyncOpenAI(
            api_key=settings.llm_api_key,
            base_url=settings.llm_base_url,
        )
    try:
        resp = await _health_llm_client.chat.completions.create(
            model=settings.llm_model,
            messages=[{"role": "user", "content": "回复：OK"}],
            max_tokens=5,
            temperature=0,
        )
        return {"status": "ok", "response": resp.choices[0].message.content}
    except Exception as exc:
        return JSONResponse(
            content={"status": "error", "message": str(exc)}, status_code=503
        )


@app.get("/", tags=["system"])
async def root():
    return {
        "name": settings.app_title,
        "version": settings.app_version,
        "docs": "/docs",
        "redoc": "/redoc",
    }
