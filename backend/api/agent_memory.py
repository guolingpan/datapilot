"""
REST API for Agent Memory System.

Endpoints:
  POST   /api/agent/memory/write          — Write new memories
  POST   /api/agent/memory/retrieve       — Retrieve relevant memories
  GET    /api/agent/memory/list/{user_id} — List user memories
  DELETE /api/agent/memory/{memory_id}    — Delete memory
  POST   /api/agent/memory/feedback       — Submit feedback on retrieved memories
  GET    /api/agent/analytics             — Memory system analytics
  GET    /api/agent/memory/strength/{memory_id} — Check memory strength
"""

from __future__ import annotations

import logging
from typing import List, Optional

from fastapi import APIRouter, HTTPException, Depends, Query
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy.ext.asyncio import AsyncSession

from backend.api.auth import get_current_user
from backend.db.memory_models import (
    get_memory_db_manager,
    UserMemory,
)
from backend.services.memory import (
    MemoryRetriever,
    MemoryPromptInjector,
    MemoryTTLManager,
    RetrievedMemory,
)
from backend.services.memory.memory_forget_curve import EbbinghausForgetCurve
from backend.services.memory.memory_lifecycle import MemoryWritePipeline

logger = logging.getLogger(__name__)

# ── Shared LLM client singleton ──────────────────────────────────────────
_shared_llm = None

def _get_shared_llm():
    """Return a process-level singleton AsyncOpenAI client."""
    global _shared_llm
    if _shared_llm is None:
        from openai import AsyncOpenAI
        from backend.config import get_settings
        settings = get_settings()
        _shared_llm = AsyncOpenAI(
            api_key=settings.llm_api_key,
            base_url=settings.llm_base_url,
        )
    return _shared_llm

router = APIRouter(prefix="/api/agent/memory", tags=["agent-memory"])


def _authorized_user_id(current_user: dict, requested_user_id: Optional[str] = None) -> str:
    """Bind memory access to JWT identity; admins may explicitly inspect a user."""
    own_user_id = current_user["user_id"]
    if not requested_user_id or requested_user_id == own_user_id:
        return own_user_id
    if current_user.get("role") == "admin":
        return requested_user_id
    raise HTTPException(status_code=403, detail="无权访问其他用户的记忆")


def _require_memory_admin(current_user: dict) -> None:
    if current_user.get("role") != "admin":
        raise HTTPException(status_code=403, detail="需要管理员权限")


# ── Request/Response DTOs ────────────────────────────────────────────────

class MemoryWriteRequest(BaseModel):
    """Request to write a memory."""
    user_id: str = Field(..., description="User ID")
    content: str = Field(..., min_length=10, max_length=2000, description="Memory content")
    memory_type: str = Field(..., pattern="^(episodic|semantic|procedural)$")
    importance_score: float = Field(default=5.0, ge=1.0, le=10.0)
    session_id: Optional[str] = None


class MemoryResponse(BaseModel):
    """Response with memory details."""
    id: str
    user_id: str
    content: str
    memory_type: str
    importance_score: float
    strength: float
    access_count: int
    created_at: str
    last_accessed_at: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)


class RetrieveRequest(BaseModel):
    """Request to retrieve memories."""
    user_id: str
    query: str = Field(..., min_length=5, max_length=500)
    embedding: List[float] = Field(default=None, description="Optional pre-computed embedding")
    top_k: Optional[int] = Field(default=5, ge=1, le=8)
    memory_types: Optional[List[str]] = None


class RetrieveResponse(BaseModel):
    """Response with retrieved memories."""
    memories: List[dict]
    count: int
    total_time_ms: float


class MemoryFeedbackRequest(BaseModel):
    """Submit feedback on retrieved memories."""
    user_id: str
    memory_id: str
    was_helpful: bool
    comment: Optional[str] = None


class MemoryListResponse(BaseModel):
    """List of memories for user."""
    memories: List[MemoryResponse]
    total: int
    episodic_count: int
    semantic_count: int
    procedural_count: int


class MemoryAnalyticsResponse(BaseModel):
    """Analytics on memory system."""
    total_memories: int
    active_memories: int
    soft_deleted_pending: int
    weak_memories: int
    by_type: dict
    avg_strength: float
    avg_importance: float
    scheduler_running: bool


# ── Helper to get session ────────────────────────────────────────────────

async def get_db_session() -> AsyncSession:
    """Dependency to get database session."""
    db_mgr = get_memory_db_manager()
    async with AsyncSession(db_mgr.engine) as session:
        yield session


# ── Endpoints ────────────────────────────────────────────────────────────

@router.post("/write", response_model=dict)
async def write_memory(
    req: MemoryWriteRequest,
    session: AsyncSession = Depends(get_db_session),
    current_user: dict = Depends(get_current_user),
):
    """
    Write a new memory.

    Goes through deduplication and writing pipeline.
    """
    effective_user_id = _authorized_user_id(current_user, req.user_id)
    try:
        from backend.services.memory import (
            ExtractedMemory,
            MemoryDeduplicator,
            MemoryWriter,
        )
        from backend.services.qdrant_service import get_qdrant_client

        settings = get_settings()

        # 1. Generate embedding (reuse shared LLM client)
        llm = _get_shared_llm()
        embed_response = await llm.embeddings.create(
            model="text-embedding-3-small",
            input=req.content,
        )
        embedding = embed_response.data[0].embedding

        # 2. Initialize components (reuse shared Qdrant client)
        qdrant = get_qdrant_client()
        if qdrant is None:
            raise HTTPException(status_code=503, detail="Qdrant not initialized")

        dedup = MemoryDeduplicator(qdrant, llm, settings.llm_model)
        writer = MemoryWriter(session, qdrant)
        pipeline = MemoryWritePipeline(session, qdrant, dedup, writer)

        # 3. Extract memory
        memory = ExtractedMemory(
            content=req.content,
            memory_type=req.memory_type,
            importance_score=req.importance_score,
        )

        # 4. Execute pipeline
        state = await pipeline.write_memory(
            memory=memory,
            embedding=embedding,
            user_id=effective_user_id,
            session_id=req.session_id,
        )

        if not state.succeeded:
            raise HTTPException(
                status_code=400,
                detail=f"Memory write failed: {state.execute_error or state.dedup_error}",
            )

        return {
            "memory_id": state.written_memory_id,
            "decision": state.dedup_decision,
            "similarity_score": state.similarity_score,
            "duration_ms": state.total_duration_ms,
        }

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Memory write failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/retrieve", response_model=RetrieveResponse)
async def retrieve_memories(
    req: RetrieveRequest,
    session: AsyncSession = Depends(get_db_session),
    current_user: dict = Depends(get_current_user),
):
    """
    Retrieve relevant memories for a query.

    Uses hybrid search (semantic + temporal + importance).
    """
    effective_user_id = _authorized_user_id(current_user, req.user_id)
    try:
        import time
        from backend.services.qdrant_service import get_qdrant_client

        settings = get_settings()
        start_time = time.time()

        # 1. Generate embedding if not provided (reuse shared LLM client)
        if not req.embedding:
            llm = _get_shared_llm()
            embed_response = await llm.embeddings.create(
                model="text-embedding-3-small",
                input=req.query,
            )
            req.embedding = embed_response.data[0].embedding

        # 2. Retrieve memories (reuse shared Qdrant client)
        qdrant = get_qdrant_client()
        if qdrant is None:
            raise HTTPException(status_code=503, detail="Qdrant not initialized")

        retriever = MemoryRetriever(session, qdrant)
        memories = await retriever.retrieve(
            query=req.query,
            embedding=req.embedding,
            user_id=effective_user_id,
            top_k=req.top_k,
            memory_types=req.memory_types,
        )

        total_time_ms = (time.time() - start_time) * 1000

        return RetrieveResponse(
            memories=[
                {
                    "id": m.memory_id,
                    "content": m.content,
                    "type": m.memory_type,
                    "composite_score": round(m.composite_score, 3),
                    "days_old": m.days_old,
                    "importance": m.importance_score,
                    "strength": round(m.strength, 3),
                }
                for m in memories
            ],
            count=len(memories),
            total_time_ms=round(total_time_ms, 2),
        )

    except Exception as e:
        logger.error(f"Memory retrieval failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/list/{user_id}", response_model=MemoryListResponse)
async def list_memories(
    user_id: str,
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    session: AsyncSession = Depends(get_db_session),
    current_user: dict = Depends(get_current_user),
):
    """
    List all memories for a user.

    Supports pagination and filtering by type.
    """
    user_id = _authorized_user_id(current_user, user_id)
    try:
        from sqlalchemy import select, and_

        # Fetch memories
        stmt = (
            select(UserMemory)
            .where(
                and_(
                    UserMemory.user_id == user_id,
                    UserMemory.is_deleted == False,
                )
            )
            .order_by(UserMemory.created_at.desc())
            .offset(offset)
            .limit(limit)
        )

        result = await session.execute(stmt)
        memories = result.scalars().all()

        # Count total (use func.count() — avoids loading all rows)
        from sqlalchemy import func

        count_stmt = select(func.count()).select_from(UserMemory).where(
            and_(
                UserMemory.user_id == user_id,
                UserMemory.is_deleted == False,
            )
        )
        count_result = await session.execute(count_stmt)
        total = count_result.scalar() or 0

        # Count by type (query DB, not just the paginated page)
        type_stmt = (
            select(UserMemory.memory_type, func.count())
            .where(
                and_(
                    UserMemory.user_id == user_id,
                    UserMemory.is_deleted == False,
                )
            )
            .group_by(UserMemory.memory_type)
        )
        type_result = await session.execute(type_stmt)
        type_counts = {row[0]: row[1] for row in type_result.all()}
        episodic = type_counts.get("episodic", 0)
        semantic = type_counts.get("semantic", 0)
        procedural = type_counts.get("procedural", 0)

        return MemoryListResponse(
            memories=[
                MemoryResponse(
                    id=m.id,
                    user_id=m.user_id,
                    content=m.content,
                    memory_type=m.memory_type,
                    importance_score=m.importance_score,
                    strength=m.strength,
                    access_count=m.access_count,
                    created_at=m.created_at.isoformat(),
                    last_accessed_at=m.last_accessed_at.isoformat() if m.last_accessed_at else None,
                )
                for m in memories
            ],
            total=total,
            episodic_count=episodic,
            semantic_count=semantic,
            procedural_count=procedural,
        )

    except Exception as e:
        logger.error(f"Memory list failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))


@router.delete("/{memory_id}")
async def delete_memory(
    memory_id: str,
    user_id: str = Query(...),
    session: AsyncSession = Depends(get_db_session),
    current_user: dict = Depends(get_current_user),
):
    """
    Delete a memory (soft delete, purged after 7 days).
    """
    user_id = _authorized_user_id(current_user, user_id)
    try:
        from sqlalchemy import select
        from datetime import datetime, timedelta

        stmt = select(UserMemory).where(
            (UserMemory.id == memory_id)
            & (UserMemory.user_id == user_id)
        )

        result = await session.execute(stmt)
        memory = result.scalar_one_or_none()

        if not memory:
            raise HTTPException(status_code=404, detail="Memory not found")

        # Soft delete
        memory.is_deleted = True
        memory.deletion_marked_at = datetime.utcnow()
        memory.expires_at = datetime.utcnow() + timedelta(days=7)

        await session.commit()

        return {"memory_id": memory_id, "status": "soft_deleted"}

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Memory deletion failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/feedback")
async def submit_feedback(
    req: MemoryFeedbackRequest,
    session: AsyncSession = Depends(get_db_session),
    current_user: dict = Depends(get_current_user),
):
    """
    Submit feedback on a memory (for learning).

    This updates importance_score based on was_helpful.
    """
    effective_user_id = _authorized_user_id(current_user, req.user_id)
    try:
        from backend.services.memory.memory_forget_curve import EbbinghausForgetCurve
        from sqlalchemy import select

        forget_curve = EbbinghausForgetCurve(session)

        # Update strength based on feedback
        await forget_curve.update_on_access(
            memory_id=req.memory_id,
            user_id=effective_user_id,
            is_helpful=req.was_helpful,
        )

        return {
            "memory_id": req.memory_id,
            "feedback": "received",
            "helpful": req.was_helpful,
        }

    except Exception as e:
        logger.error(f"Feedback submission failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/analytics", response_model=MemoryAnalyticsResponse)
async def get_analytics(
    user_id: Optional[str] = None,
    session: AsyncSession = Depends(get_db_session),
    current_user: dict = Depends(get_current_user),
):
    """
    Get system-wide memory analytics.

    If user_id provided, get per-user stats.
    """
    if user_id:
        user_id = _authorized_user_id(current_user, user_id)
    else:
        _require_memory_admin(current_user)
    try:
        from sqlalchemy import select, func

        forget_curve = EbbinghausForgetCurve(session)
        ttl_mgr = MemoryTTLManager(session)

        if user_id:
            stats = await forget_curve.get_stability_stats(user_id)
        else:
            # Global stats — use SQL aggregation instead of loading all rows
            total_stmt = select(func.count()).select_from(UserMemory)
            total = (await session.execute(total_stmt)).scalar() or 0

            type_stmt = (
                select(UserMemory.memory_type, func.count())
                .group_by(UserMemory.memory_type)
            )
            type_result = await session.execute(type_stmt)
            by_type = {row[0]: row[1] for row in type_result.all()}

            stats = {
                "total": total,
                "by_type": by_type,
            }

        cleanup_stats = await ttl_mgr.get_cleanup_stats()

        return MemoryAnalyticsResponse(
            total_memories=stats.get("total", 0),
            active_memories=cleanup_stats.get("active_memories", 0),
            soft_deleted_pending=cleanup_stats.get("soft_deleted_pending", 0),
            weak_memories=cleanup_stats.get("weak_memories", 0),
            by_type=stats.get("by_type", {}),
            avg_strength=stats.get("avg_strength", 0.0),
            avg_importance=0.0,  # Not yet calculated
            scheduler_running=cleanup_stats.get("scheduler_running", False),
        )

    except Exception as e:
        logger.error(f"Analytics retrieval failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/strength/{memory_id}")
async def get_memory_strength(
    memory_id: str,
    user_id: str = Query(...),
    session: AsyncSession = Depends(get_db_session),
    current_user: dict = Depends(get_current_user),
):
    """
    Check memory strength and explain it.
    """
    user_id = _authorized_user_id(current_user, user_id)
    try:
        from sqlalchemy import select
        from backend.services.memory.memory_forget_curve import EbbinghausForgetCurve

        # Fetch memory
        stmt = select(UserMemory).where(
            (UserMemory.id == memory_id)
            & (UserMemory.user_id == user_id)
        )

        result = await session.execute(stmt)
        memory = result.scalar_one_or_none()

        if not memory:
            raise HTTPException(status_code=404, detail="Memory not found")

        forget_curve = EbbinghausForgetCurve(session)
        explanation = forget_curve.explain_strength(memory.strength)

        return {
            "memory_id": memory_id,
            "strength": round(memory.strength, 3),
            "access_count": memory.access_count,
            "days_old": (datetime.utcnow() - memory.created_at).days,
            "explanation": explanation,
            "type": memory.memory_type,
            "importance": memory.importance_score,
        }

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Strength check failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/cleanup")
async def trigger_cleanup(
    user_id: Optional[str] = None,
    dry_run: bool = Query(False),
    session: AsyncSession = Depends(get_db_session),
    current_user: dict = Depends(get_current_user),
):
    """
    Trigger manual memory cleanup.

    Useful for testing/admin operations.
    """
    _require_memory_admin(current_user)
    if user_id:
        _authorized_user_id(current_user, user_id)
    try:
        ttl_mgr = MemoryTTLManager(session)

        if dry_run:
            result = await ttl_mgr.manual_cleanup(dry_run=True)
            return {
                "status": "dry_run",
                "would_delete": result.get("would_delete", 0),
            }
        else:
            soft_deleted, hard_deleted = await ttl_mgr.cleanup_expired_memories()
            return {
                "status": "completed",
                "soft_deleted": soft_deleted,
                "hard_deleted": hard_deleted,
            }

    except Exception as e:
        logger.error(f"Cleanup failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))


# Import needed for type hints
from datetime import datetime
