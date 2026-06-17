"""
Memory system ORM models for Agent intelligent memory management.

Schema:
    user_memories         — Core memory storage with vector metadata
    memory_access_logs    — Access history for strength calculation (monthly partition)
    memory_relationships  — Memory relationship graph (episodic memory association)
    short_term_memories   — Session-scoped short-term memory backup
    memory_query_logs     — Memory retrieval logging for analytics
    memory_configs        — Per-user memory configuration and preferences
"""

from __future__ import annotations

import json
import logging
from datetime import datetime
from typing import Optional
from uuid import uuid4

from sqlalchemy import (
    Column, String, Text, Float, Integer, DateTime, Boolean, Enum, JSON, ForeignKey,
    Index, UniqueConstraint, create_engine, select, func
)
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession, async_sessionmaker
from sqlalchemy.orm import DeclarativeBase, relationship, Session as OrmSession

logger = logging.getLogger(__name__)


class Base(DeclarativeBase):
    """SQLAlchemy declarative base for memory system."""
    pass


class UserMemory(Base):
    """Core memory storage table (no embedding field - vectors stored in Qdrant)."""
    __tablename__ = "user_memories"

    # Primary identifiers
    id = Column(String(36), primary_key=True, default=lambda: str(uuid4()))
    user_id = Column(String(50), nullable=False, index=True)
    conversation_id = Column(String(50), nullable=True)

    # Content and type
    content = Column(Text, nullable=False)
    memory_type = Column(
        Enum("episodic", "semantic", "procedural", name="memory_type_enum"),
        nullable=False,
        index=True
    )
    embedding_model = Column(String(50), default="text-embedding-3-small")

    # Timestamps (通用字段)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False, index=True)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    is_deleted = Column("is_del", Boolean, default=False, nullable=False, index=True)  # Python: is_deleted, DB: is_del

    # Memory lifecycle
    expires_at = Column(DateTime, nullable=True)
    deletion_marked_at = Column(DateTime, nullable=True)  # 软删除时间戳

    # Memory strength (Ebbinghaus forgetting curve)
    importance_score = Column(Float, default=5.0)  # 1-10
    strength = Column(Float, default=1.0)           # 0-1
    access_count = Column(Integer, default=0)
    last_accessed_at = Column(DateTime, nullable=True)

    # Relations and metadata
    related_memory_ids = Column(JSON, default=lambda: [])
    extra_metadata = Column(JSON, default=lambda: {})

    # Deduplication
    is_duplicate = Column(Boolean, default=False)
    duplicate_of_id = Column(String(36), nullable=True)

    # Indexes for common queries
    __table_args__ = (
        Index('idx_user_created', 'user_id', 'created_at'),
        Index('idx_user_type', 'user_id', 'memory_type'),
        Index('idx_user_expires', 'user_id', 'expires_at'),
        Index('idx_user_strength', 'user_id', 'strength'),
        Index('idx_user_deleted', 'user_id', 'is_del'),
    )


class MemoryAccessLog(Base):
    """Memory access log for strength calculation and analytics."""
    __tablename__ = "memory_access_logs"

    id = Column(Integer, primary_key=True, autoincrement=True)
    memory_id = Column(String(36), ForeignKey('user_memories.id'), nullable=False, index=True)
    user_id = Column(String(50), nullable=False, index=True)
    accessed_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    context = Column(JSON, nullable=True)
    was_helpful = Column(Boolean, nullable=True)

    # 通用字段
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    is_deleted = Column("is_del", Boolean, default=False, nullable=False)  # Python: is_deleted, DB: is_del

    # Indexes
    __table_args__ = (
        Index('idx_memory_accessed', 'memory_id', 'accessed_at'),
        Index('idx_user_accessed', 'user_id', 'accessed_at'),
    )

    # Note: Should be partitioned by month in production:
    # PARTITION BY RANGE (YEAR(accessed_at) * 100 + MONTH(accessed_at))
    # for efficient old data cleanup


class MemoryRelationship(Base):
    """Memory relationship graph for contextual associations."""
    __tablename__ = "memory_relationships"

    id = Column(Integer, primary_key=True, autoincrement=True)
    user_id = Column(String(50), nullable=False, index=True)
    source_memory_id = Column(String(36), ForeignKey('user_memories.id'), nullable=False)
    target_memory_id = Column(String(36), ForeignKey('user_memories.id'), nullable=False)

    # Relationship metadata
    relationship_type = Column(String(50))  # 'related', 'causes', 'contradicts', 'refines'
    strength = Column(Float, default=0.7)

    # 通用字段
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    is_deleted = Column("is_del", Boolean, default=False, nullable=False)  # Python: is_deleted, DB: is_del

    # Ensure no duplicate edges
    __table_args__ = (
        UniqueConstraint('source_memory_id', 'target_memory_id', name='uk_memory_rel'),
        Index('idx_user_rel', 'user_id'),
    )


class ShortTermMemory(Base):
    """Short-term memory (session-scoped conversation backup)."""
    __tablename__ = "short_term_memories"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid4()))
    session_id = Column(String(50), nullable=False, index=True)
    user_id = Column(String(50), nullable=False, index=True)

    message_role = Column(String(20), nullable=False)  # 'user' or 'assistant'
    message_content = Column(Text, nullable=False)

    # 通用字段
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    is_deleted = Column("is_del", Boolean, default=False, nullable=False)  # Python: is_deleted, DB: is_del

    expires_at = Column(DateTime, nullable=True)

    __table_args__ = (
        Index('idx_session_created', 'session_id', 'created_at'),
        Index('idx_user_session', 'user_id', 'session_id'),
    )


class MemoryQueryLog(Base):
    """Memory retrieval logging for analytics and debugging."""
    __tablename__ = "memory_query_logs"

    id = Column(Integer, primary_key=True, autoincrement=True)
    user_id = Column(String(50), nullable=False, index=True)
    query_text = Column(Text, nullable=False)

    # Retrieval results (JSON arrays/dicts)
    retrieved_memory_ids = Column(JSON)
    retrieval_scores = Column(JSON)  # {memory_id: score}
    retrieval_method = Column(String(50), default='hybrid')  # 'hybrid', 'semantic', 'temporal'

    # Effectiveness feedback
    was_helpful = Column(Boolean, nullable=True)
    num_tokens_saved = Column(Integer, nullable=True)

    # 通用字段
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    is_deleted = Column("is_del", Boolean, default=False, nullable=False)  # Python: is_deleted, DB: is_del

    __table_args__ = (
        Index('idx_user_query_created', 'user_id', 'created_at'),
    )


class MemoryConfig(Base):
    """Per-user memory system configuration."""
    __tablename__ = "memory_configs"

    user_id = Column(String(50), primary_key=True)

    # TTL configuration (in days)
    episodic_ttl_days = Column(Integer, default=90)
    semantic_ttl_days = Column(Integer, default=365)
    procedural_ttl_days = Column(Integer, default=730)

    # Retrieval configuration
    retrieval_top_k = Column(Integer, default=5)
    retrieval_threshold = Column(Float, default=0.7)

    # Ebbinghaus forgetting curve parameter
    forgetting_curve_alpha = Column(Float, default=2.0)

    # Feature flags
    enable_memory = Column(Boolean, default=True)
    auto_cleanup = Column(Boolean, default=True)

    # 通用字段
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    is_deleted = Column("is_del", Boolean, default=False, nullable=False)  # Python: is_deleted, DB: is_del


# Database initialization and session management

class MemoryDatabaseManager:
    """Async database manager for memory system."""

    def __init__(self, db_url: str):
        """Initialize async SQLAlchemy engine.

        Args:
            db_url: MySQL connection URL, e.g. 'mysql+aiomysql://user:pass@host:3306/db'
        """
        self.engine = None
        self.SessionLocal = None
        self.db_url = db_url

    async def initialize(self):
        """Initialize async engine and session factory."""
        is_sqlite = self.db_url.startswith("sqlite")
        engine_kwargs = {"echo": False}
        if not is_sqlite:
            engine_kwargs.update({"pool_size": 20, "max_overflow": 10, "pool_pre_ping": True})
        self.engine = create_async_engine(self.db_url, **engine_kwargs)

        self.SessionLocal = async_sessionmaker(
            self.engine,
            class_=AsyncSession,
            expire_on_commit=False,
        )

        # Create all tables
        async with self.engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)

        logger.info("Memory database initialized successfully")

    async def close(self):
        """Close database connections."""
        if self.engine:
            await self.engine.dispose()
            logger.info("Memory database connections closed")

    def get_session(self) -> AsyncSession:
        """Get a new database session."""
        if not self.SessionLocal:
            raise RuntimeError("Database not initialized. Call initialize() first.")
        return self.SessionLocal()


# Global instance (lazy-loaded in main.py)
_memory_db_manager: Optional[MemoryDatabaseManager] = None


def get_memory_db_manager() -> MemoryDatabaseManager:
    """Get the global memory database manager."""
    global _memory_db_manager
    if not _memory_db_manager:
        from backend.config import get_settings
        settings = get_settings()
        if settings.mysql_host == "sqlite":
            import os
            db_path = os.path.join(os.path.dirname(settings.session_db_path), "memory.db")
            db_url = f"sqlite+aiosqlite:///{db_path}"
        else:
            db_url = (
                f"mysql+aiomysql://{settings.mysql_user}:{settings.mysql_password}"
                f"@{settings.mysql_host}:{settings.mysql_port}/{settings.mysql_database}"
            )
        _memory_db_manager = MemoryDatabaseManager(db_url=db_url)
    return _memory_db_manager


async def get_memory_session() -> AsyncSession:
    """Get a new memory database session (dependency injection)."""
    manager = get_memory_db_manager()
    async with manager.get_session() as session:
        yield session
