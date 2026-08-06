"""
Async MySQL-based session & message store (SQLAlchemy).

Replaces aiosqlite for production MySQL deployments.
Schema:
    sessions  — id, title, mode, created_at, updated_at, message_count
    messages  — id, session_id, role, content, sql, chart_type, created_at
    lineage_patches — id, source_table, target_table, description, tool, created_by, created_at, active
"""
from __future__ import annotations

import json
import logging
from datetime import datetime
from typing import List, Optional
from uuid import uuid4

from sqlalchemy import Column, String, Text, DateTime, Integer, ForeignKey, Index, create_engine, select, func, text
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession, async_sessionmaker
from sqlalchemy.orm import DeclarativeBase, relationship

from backend.config import get_settings
from backend.models.lineage import ManualLineagePatch
from backend.models.session import Message, Session

logger = logging.getLogger(__name__)


class Base(DeclarativeBase):
    """SQLAlchemy declarative base."""
    pass


class SessionModel(Base):
    """ORM model for sessions table."""
    __tablename__ = "sessions"

    id = Column(String(36), primary_key=True)
    title = Column(String(255), nullable=False, default="新对话")
    mode = Column(String(50), nullable=False, default="analytics")
    user_id = Column(String(36), nullable=True, index=True)
    expert_id = Column(String(100), nullable=True, index=True)
    expert_context_json = Column(Text, nullable=True)
    created_at = Column(DateTime, nullable=False)
    updated_at = Column(DateTime, nullable=False)
    message_count = Column(Integer, nullable=False, default=0)

    messages = relationship("MessageModel", cascade="all, delete-orphan")


class MessageModel(Base):
    """ORM model for messages table."""
    __tablename__ = "messages"

    id = Column(String(36), primary_key=True)
    session_id = Column(String(36), ForeignKey("sessions.id", ondelete="CASCADE"), nullable=False)
    role = Column(String(50), nullable=False)
    content = Column(Text, nullable=False)
    sql = Column(Text, nullable=True)
    chart_type = Column(String(50), nullable=True)
    created_at = Column(DateTime, nullable=False)

    __table_args__ = (
        Index("idx_messages_session", "session_id", "created_at"),
    )


class LineagePatchModel(Base):
    """ORM model for lineage_patches table."""
    __tablename__ = "lineage_patches"

    id = Column(String(36), primary_key=True)
    source_table = Column(String(255), nullable=False)
    target_table = Column(String(255), nullable=False)
    description = Column(Text, nullable=False, default="")
    tool = Column(String(50), nullable=False, default="manual")
    created_by = Column(String(100), nullable=False, default="admin")
    created_at = Column(DateTime, nullable=False)
    active = Column(Integer, nullable=False, default=1)

    __table_args__ = (
        Index("idx_patches_target", "target_table", "active"),
        Index("idx_patches_source", "source_table", "active"),
    )


class MySQLSessionStore:
    """Async MySQL session and message store (SQLAlchemy)."""

    def __init__(self, engine_url: Optional[str] = None) -> None:
        settings = get_settings()
        if engine_url is None:
            engine_url = (
                f"mysql+aiomysql://{settings.mysql_user}:{settings.mysql_password}"
                f"@{settings.mysql_host}:{settings.mysql_port}/{settings.mysql_database}"
            )
        self._engine_url = engine_url
        self._engine = None
        self._AsyncSessionLocal = None

    async def init(self) -> None:
        """Initialize async engine and create tables."""
        self._engine = create_async_engine(
            self._engine_url,
            pool_size=get_settings().mysql_pool_size,
            max_overflow=10,
            echo=False,
        )
        self._AsyncSessionLocal = async_sessionmaker(
            self._engine, class_=AsyncSession, expire_on_commit=False
        )

        # Create tables
        async with self._engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)
            # create_all() does not add columns to an existing table. Keep
            # databases created before per-user sessions backward compatible.
            try:
                await conn.execute(text("ALTER TABLE sessions ADD COLUMN user_id VARCHAR(36) NULL"))
                await conn.execute(text("CREATE INDEX idx_sessions_user_id ON sessions (user_id)"))
            except Exception as exc:
                logger.debug("sessions.user_id migration skipped (may already exist): %s", exc)
            for statement in (
                "ALTER TABLE sessions ADD COLUMN expert_id VARCHAR(100) NULL",
                "ALTER TABLE sessions ADD COLUMN expert_context_json TEXT NULL",
            ):
                try:
                    await conn.execute(text(statement))
                except Exception as exc:
                    logger.debug("expert session migration skipped: %s", exc)

        logger.info("MySQLSessionStore initialized at %s", self._engine_url.split("@")[1])

    async def close(self) -> None:
        """Close the async engine."""
        if self._engine:
            await self._engine.dispose()

    def _get_session_maker(self):
        if self._AsyncSessionLocal is None:
            raise RuntimeError("Store not initialized. Call init() first.")
        return self._AsyncSessionLocal

    # ── Session CRUD ─────────────────────────────────────────────────────────

    async def create_session(
        self, title: str = "新对话", mode: str = "analytics", user_id: Optional[str] = None,
        expert_id: Optional[str] = None, expert_context: Optional[dict] = None,
    ) -> Session:
        now = datetime.now()
        session = Session(
            id=str(uuid4()),
            title=title,
            mode=mode,
            user_id=user_id,
            expert_id=expert_id,
            expert_context=expert_context,
            created_at=now,
            updated_at=now,
        )
        session_model = SessionModel(
            id=session.id,
            title=session.title,
            mode=session.mode,
            user_id=session.user_id,
            expert_id=session.expert_id,
            expert_context_json=json.dumps(session.expert_context, ensure_ascii=False) if session.expert_context else None,
            created_at=now,
            updated_at=now,
            message_count=0,
        )

        async with self._get_session_maker()() as db:
            db.add(session_model)
            await db.commit()

        return session

    async def get_session(self, session_id: str) -> Optional[Session]:
        async with self._get_session_maker()() as db:
            result = await db.execute(
                select(SessionModel).where(SessionModel.id == session_id)
            )
            row = result.scalar_one_or_none()
            return _model_to_session(row) if row else None

    async def list_sessions(
        self, limit: int = 50, offset: int = 0, user_id: Optional[str] = None
    ) -> List[Session]:
        async with self._get_session_maker()() as db:
            query = select(SessionModel)
            if user_id is not None:
                query = query.where(SessionModel.user_id == user_id)
            result = await db.execute(
                query.order_by(SessionModel.updated_at.desc()).limit(limit).offset(offset)
            )
            rows = result.scalars().all()
            return [_model_to_session(r) for r in rows]

    async def count_sessions(self, user_id: Optional[str] = None) -> int:
        async with self._get_session_maker()() as db:
            query = select(func.count()).select_from(SessionModel)
            if user_id is not None:
                query = query.where(SessionModel.user_id == user_id)
            result = await db.execute(query)
            return result.scalar() or 0

    async def update_session(self, session_id: str, title: Optional[str] = None, mode: Optional[str] = None,
                             expert_id: Optional[str] = None, expert_context: Optional[dict] = None) -> None:
        async with self._get_session_maker()() as db:
            result = await db.execute(
                select(SessionModel).where(SessionModel.id == session_id)
            )
            session_model = result.scalar_one_or_none()
            if session_model:
                if title is not None:
                    session_model.title = title
                if mode is not None:
                    session_model.mode = mode
                if expert_id is not None:
                    session_model.expert_id = expert_id
                if expert_context is not None:
                    session_model.expert_context_json = json.dumps(expert_context, ensure_ascii=False)
                session_model.updated_at = datetime.now()
                await db.commit()

    async def delete_session(self, session_id: str) -> bool:
        async with self._get_session_maker()() as db:
            result = await db.execute(
                select(SessionModel).where(SessionModel.id == session_id)
            )
            session_model = result.scalar_one_or_none()
            if session_model:
                await db.delete(session_model)
                await db.commit()
                return True
            return False

    # ── Message CRUD ─────────────────────────────────────────────────────────

    async def add_message(self, message: Message) -> Message:
        now = datetime.now()
        message_model = MessageModel(
            id=message.id,
            session_id=message.session_id,
            role=message.role,
            content=message.content,
            sql=message.sql,
            chart_type=message.chart_type,
            created_at=now,
        )

        async with self._get_session_maker()() as db:
            db.add(message_model)

            # Update session message count
            result = await db.execute(
                select(SessionModel).where(SessionModel.id == message.session_id)
            )
            session_model = result.scalar_one_or_none()
            if session_model:
                session_model.message_count += 1
                session_model.updated_at = now

            await db.commit()

        return message

    async def get_messages(
        self, session_id: str, limit: int = 100, offset: int = 0
    ) -> List[Message]:
        async with self._get_session_maker()() as db:
            result = await db.execute(
                select(MessageModel)
                .where(MessageModel.session_id == session_id)
                .order_by(MessageModel.created_at.asc())
                .limit(limit)
                .offset(offset)
            )
            rows = result.scalars().all()
            return [_model_to_message(r) for r in rows]

    async def get_context_window(self, session_id: str) -> List[Message]:
        """Return the last N turns for LLM context."""
        limit = get_settings().context_window_turns * 2  # each turn = user + assistant
        async with self._get_session_maker()() as db:
            result = await db.execute(
                select(MessageModel)
                .where(MessageModel.session_id == session_id)
                .order_by(MessageModel.created_at.desc())
                .limit(limit)
            )
            rows = result.scalars().all()
            return list(reversed([_model_to_message(r) for r in rows]))

    async def count_messages(self, session_id: str) -> int:
        async with self._get_session_maker()() as db:
            result = await db.execute(
                select(func.count()).select_from(MessageModel).where(MessageModel.session_id == session_id)
            )
            return result.scalar() or 0

    # ── Lineage Patch CRUD ───────────────────────────────────────────────────

    async def create_patch(self, patch: ManualLineagePatch) -> ManualLineagePatch:
        patch_model = LineagePatchModel(
            id=patch.id,
            source_table=patch.source_table,
            target_table=patch.target_table,
            description=patch.description,
            tool=patch.tool,
            created_by=patch.created_by,
            created_at=patch.created_at,
            active=1 if patch.active else 0,
        )

        async with self._get_session_maker()() as db:
            db.add(patch_model)
            await db.commit()

        return patch

    async def list_patches(self, active_only: bool = False) -> List[ManualLineagePatch]:
        async with self._get_session_maker()() as db:
            query = select(LineagePatchModel)
            if active_only:
                query = query.where(LineagePatchModel.active == 1)
            query = query.order_by(LineagePatchModel.created_at.desc())

            result = await db.execute(query)
            rows = result.scalars().all()
            return [_model_to_patch(r) for r in rows]

    async def delete_patch(self, patch_id: str) -> bool:
        async with self._get_session_maker()() as db:
            result = await db.execute(
                select(LineagePatchModel).where(LineagePatchModel.id == patch_id)
            )
            patch_model = result.scalar_one_or_none()
            if patch_model:
                await db.delete(patch_model)
                await db.commit()
                return True
            return False

    async def toggle_patch(self, patch_id: str, active: bool) -> bool:
        async with self._get_session_maker()() as db:
            result = await db.execute(
                select(LineagePatchModel).where(LineagePatchModel.id == patch_id)
            )
            patch_model = result.scalar_one_or_none()
            if patch_model:
                patch_model.active = 1 if active else 0
                await db.commit()
                return True
            return False


# ── Row converters ──────────────────────────────────────────────────────────

def _model_to_session(model: SessionModel) -> Session:
    return Session(
        id=model.id,
        title=model.title,
        mode=model.mode or "analytics",
        user_id=model.user_id,
        expert_id=model.expert_id,
        expert_context=json.loads(model.expert_context_json) if model.expert_context_json else None,
        created_at=model.created_at,
        updated_at=model.updated_at,
        message_count=model.message_count,
    )


def _model_to_message(model: MessageModel) -> Message:
    return Message(
        id=model.id,
        session_id=model.session_id,
        role=model.role,
        content=model.content,
        sql=model.sql,
        chart_type=model.chart_type,
        created_at=model.created_at,
    )


def _model_to_patch(model: LineagePatchModel) -> ManualLineagePatch:
    return ManualLineagePatch(
        id=model.id,
        source_table=model.source_table,
        target_table=model.target_table,
        description=model.description,
        tool=model.tool,
        created_by=model.created_by,
        created_at=model.created_at,
        active=bool(model.active),
    )


# ── Singleton ────────────────────────────────────────────────────────────────

_mysql_store_instance: Optional[MySQLSessionStore] = None


def get_mysql_session_store() -> MySQLSessionStore:
    global _mysql_store_instance
    if _mysql_store_instance is None:
        _mysql_store_instance = MySQLSessionStore()
    return _mysql_store_instance
