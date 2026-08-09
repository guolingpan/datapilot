"""
Async session & message store (SQLite or MySQL, auto-selected by config).

If mysql_host == "sqlite": uses SQLite (local development)
Otherwise: uses MySQL (production)

Schema:
    sessions  — id, title, mode, created_at, updated_at, message_count
    messages  — id, session_id, role, content, sql, chart_type, created_at
"""
from __future__ import annotations

import json
import logging
import os
from datetime import datetime
from typing import List, Optional
from uuid import uuid4

import aiosqlite

from backend.config import get_settings
from backend.models.lineage import ManualLineagePatch
from backend.models.session import Message, Session

logger = logging.getLogger(__name__)

_DDL = """
CREATE TABLE IF NOT EXISTS sessions (
    id           TEXT PRIMARY KEY,
    title        TEXT NOT NULL DEFAULT '新对话',
    mode         TEXT NOT NULL DEFAULT 'analytics',
    user_id      TEXT,
    expert_id    TEXT,
    expert_context_json TEXT,
    created_at   TEXT NOT NULL,
    updated_at   TEXT NOT NULL,
    message_count INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS messages (
    id           TEXT PRIMARY KEY,
    session_id   TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
    role         TEXT NOT NULL,
    content      TEXT NOT NULL,
    sql          TEXT,
    chart_type   TEXT,
    created_at   TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_messages_session ON messages(session_id, created_at);

CREATE TABLE IF NOT EXISTS lineage_patches (
    id           TEXT PRIMARY KEY,
    source_table TEXT NOT NULL,
    target_table TEXT NOT NULL,
    description  TEXT NOT NULL DEFAULT '',
    tool         TEXT NOT NULL DEFAULT 'manual',
    created_by   TEXT NOT NULL DEFAULT 'admin',
    created_at   TEXT NOT NULL,
    active       INTEGER NOT NULL DEFAULT 1
);

CREATE INDEX IF NOT EXISTS idx_patches_target ON lineage_patches(target_table, active);
CREATE INDEX IF NOT EXISTS idx_patches_source ON lineage_patches(source_table, active);

CREATE TABLE IF NOT EXISTS app_schema_migrations (
    component    TEXT NOT NULL,
    version      INTEGER NOT NULL,
    applied_at   TEXT NOT NULL,
    PRIMARY KEY (component, version)
);
"""


class SessionStore:
    """Async SQLite session and message store."""

    def __init__(self, db_path: Optional[str] = None) -> None:
        self._db_path = db_path or get_settings().session_db_path
        os.makedirs(os.path.dirname(self._db_path), exist_ok=True)

    async def init(self) -> None:
        """Create tables if they don't exist. Call once on app startup."""
        async with aiosqlite.connect(self._db_path) as db:
            await db.executescript(_DDL)
            # 兼容旧数据：如果 mode 列不存在，添加之
            try:
                await db.execute(
                    "ALTER TABLE sessions ADD COLUMN mode TEXT NOT NULL DEFAULT 'analytics'"
                )
            except Exception as exc:
                logger.debug("sessions.mode column migration skipped (may already exist): %s", exc)
            # 兼容旧数据：如果 user_id 列不存在，添加之
            try:
                await db.execute(
                    "ALTER TABLE sessions ADD COLUMN user_id TEXT"
                )
            except Exception as exc:
                logger.debug("sessions.user_id column migration skipped (may already exist): %s", exc)
            for statement in (
                "ALTER TABLE sessions ADD COLUMN expert_id TEXT",
                "ALTER TABLE sessions ADD COLUMN expert_context_json TEXT",
            ):
                try:
                    await db.execute(statement)
                except Exception as exc:
                    logger.debug("expert session migration skipped: %s", exc)
            await db.execute(
                "INSERT OR IGNORE INTO app_schema_migrations(component, version, applied_at) VALUES(?,?,?)",
                ("session_store", 2, datetime.now().isoformat()),
            )
            await db.commit()
        logger.info("SessionStore initialized at %s", self._db_path)

    # ── Session CRUD ─────────────────────────────────────────────────────────

    async def create_session(
        self, title: str = "新对话", mode: str = "analytics", user_id: Optional[str] = None,
        expert_id: Optional[str] = None, expert_context: Optional[dict] = None,
    ) -> Session:
        now = datetime.now().isoformat()
        session = Session(
            id=str(uuid4()),
            title=title,
            mode=mode,
            user_id=user_id,
            expert_id=expert_id,
            expert_context=expert_context,
            created_at=datetime.now(),
            updated_at=datetime.now(),
        )
        async with aiosqlite.connect(self._db_path) as db:
            await db.execute(
                "INSERT INTO sessions(id, title, mode, user_id, expert_id, expert_context_json, created_at, updated_at, message_count)"
                " VALUES (?,?,?,?,?,?,?,?,?)",
                (session.id, session.title, session.mode, session.user_id, session.expert_id,
                 json.dumps(session.expert_context, ensure_ascii=False) if session.expert_context else None,
                 now, now, 0),
            )
            await db.commit()
        return session

    async def get_session(self, session_id: str) -> Optional[Session]:
        async with aiosqlite.connect(self._db_path) as db:
            db.row_factory = aiosqlite.Row
            async with db.execute(
                "SELECT * FROM sessions WHERE id = ?", (session_id,)
            ) as cursor:
                row = await cursor.fetchone()
                return _row_to_session(row) if row else None

    async def list_sessions(self, limit: int = 50, offset: int = 0, user_id: Optional[str] = None) -> List[Session]:
        async with aiosqlite.connect(self._db_path) as db:
            db.row_factory = aiosqlite.Row
            if user_id:
                sql = "SELECT * FROM sessions WHERE user_id = ? ORDER BY updated_at DESC LIMIT ? OFFSET ?"
                params = (user_id, limit, offset)
            else:
                sql = "SELECT * FROM sessions ORDER BY updated_at DESC LIMIT ? OFFSET ?"
                params = (limit, offset)
            async with db.execute(sql, params) as cursor:
                rows = await cursor.fetchall()
                return [_row_to_session(r) for r in rows]

    async def count_sessions(self, user_id: Optional[str] = None) -> int:
        async with aiosqlite.connect(self._db_path) as db:
            if user_id:
                async with db.execute("SELECT COUNT(*) FROM sessions WHERE user_id = ?", (user_id,)) as cur:
                    row = await cur.fetchone()
            else:
                async with db.execute("SELECT COUNT(*) FROM sessions") as cur:
                    row = await cur.fetchone()
            return row[0] if row else 0

    async def update_session(self, session_id: str, title: Optional[str] = None, mode: Optional[str] = None,
                             expert_id: Optional[str] = None, expert_context: Optional[dict] = None) -> None:
        fields: list[str] = ["updated_at=?"]
        values: list[str] = [datetime.now().isoformat()]
        if title is not None:
            fields.append("title=?")
            values.append(title)
        if mode is not None:
            fields.append("mode=?")
            values.append(mode)
        if expert_id is not None:
            fields.append("expert_id=?")
            values.append(expert_id)
        if expert_context is not None:
            fields.append("expert_context_json=?")
            values.append(json.dumps(expert_context, ensure_ascii=False))
        values.append(session_id)

        async with aiosqlite.connect(self._db_path) as db:
            await db.execute(
                f"UPDATE sessions SET {', '.join(fields)} WHERE id=?",
                tuple(values),
            )
            await db.commit()

    async def update_session_title(self, session_id: str, title: str) -> None:
        await self.update_session(session_id, title=title)

    async def delete_session(self, session_id: str) -> bool:
        async with aiosqlite.connect(self._db_path) as db:
            cursor = await db.execute(
                "DELETE FROM sessions WHERE id=?", (session_id,)
            )
            await db.commit()
            return cursor.rowcount > 0

    # ── Message CRUD ─────────────────────────────────────────────────────────

    async def add_message(self, message: Message) -> Message:
        now = datetime.now().isoformat()
        async with aiosqlite.connect(self._db_path) as db:
            await db.execute(
                "INSERT INTO messages(id, session_id, role, content, sql, chart_type, created_at)"
                " VALUES (?,?,?,?,?,?,?)",
                (
                    message.id, message.session_id, message.role,
                    message.content, message.sql, message.chart_type, now,
                ),
            )
            await db.execute(
                "UPDATE sessions SET updated_at=?, message_count=message_count+1"
                " WHERE id=?",
                (now, message.session_id),
            )
            await db.commit()
        return message

    async def get_messages(
        self, session_id: str, limit: int = 100, offset: int = 0
    ) -> List[Message]:
        async with aiosqlite.connect(self._db_path) as db:
            db.row_factory = aiosqlite.Row
            async with db.execute(
                "SELECT * FROM messages WHERE session_id=?"
                " ORDER BY created_at ASC LIMIT ? OFFSET ?",
                (session_id, limit, offset),
            ) as cursor:
                rows = await cursor.fetchall()
                return [_row_to_message(r) for r in rows]

    async def get_context_window(self, session_id: str) -> List[Message]:
        """
        Return recent messages for LLM context, truncated by Token budget.

        Fetches the last context_window_turns*2 messages as candidates, then
        walks newest-first and stops when the estimated token count (chars/4)
        exceeds context_max_tokens. Always includes at least the latest message.
        """
        settings = get_settings()
        candidate_limit = settings.context_window_turns * 2
        max_tokens = settings.context_max_tokens

        async with aiosqlite.connect(self._db_path) as db:
            db.row_factory = aiosqlite.Row
            async with db.execute(
                "SELECT * FROM messages WHERE session_id=?"
                " ORDER BY created_at DESC LIMIT ?",
                (session_id, candidate_limit),
            ) as cursor:
                rows = await cursor.fetchall()

        candidates: List[Message] = [_row_to_message(r) for r in rows]  # newest first

        # Walk newest-to-oldest, accumulate estimated tokens (chars / 4)
        selected: List[Message] = []
        token_budget = max_tokens
        for msg in candidates:
            est_tokens = max(1, len(msg.content) // 4)
            if selected and token_budget - est_tokens < 0:
                break
            selected.append(msg)
            token_budget -= est_tokens

        return list(reversed(selected))  # restore chronological order

    async def count_messages(self, session_id: str) -> int:
        async with aiosqlite.connect(self._db_path) as db:
            async with db.execute(
                "SELECT COUNT(*) FROM messages WHERE session_id=?", (session_id,)
            ) as cur:
                row = await cur.fetchone()
                return row[0] if row else 0

    # ── Lineage Patch CRUD ───────────────────────────────────────────────────

    async def create_patch(self, patch: ManualLineagePatch) -> ManualLineagePatch:
        async with aiosqlite.connect(self._db_path) as db:
            await db.execute(
                "INSERT INTO lineage_patches"
                " (id, source_table, target_table, description, tool, created_by, created_at, active)"
                " VALUES (?,?,?,?,?,?,?,?)",
                (
                    patch.id, patch.source_table, patch.target_table,
                    patch.description, patch.tool, patch.created_by,
                    patch.created_at, 1 if patch.active else 0,
                ),
            )
            await db.commit()
        return patch

    async def list_patches(self, active_only: bool = False) -> List[ManualLineagePatch]:
        where = "WHERE active=1" if active_only else ""
        async with aiosqlite.connect(self._db_path) as db:
            db.row_factory = aiosqlite.Row
            async with db.execute(
                f"SELECT * FROM lineage_patches {where} ORDER BY created_at DESC"
            ) as cursor:
                rows = await cursor.fetchall()
                return [_row_to_patch(r) for r in rows]

    async def delete_patch(self, patch_id: str) -> bool:
        async with aiosqlite.connect(self._db_path) as db:
            cursor = await db.execute(
                "DELETE FROM lineage_patches WHERE id=?", (patch_id,)
            )
            await db.commit()
            return cursor.rowcount > 0

    async def toggle_patch(self, patch_id: str, active: bool) -> bool:
        async with aiosqlite.connect(self._db_path) as db:
            cursor = await db.execute(
                "UPDATE lineage_patches SET active=? WHERE id=?",
                (1 if active else 0, patch_id),
            )
            await db.commit()
            return cursor.rowcount > 0


# ── Row converters ───────────────────────────────────────────────────────────

def _row_to_session(row: aiosqlite.Row) -> Session:
    keys = set(row.keys())
    return Session(
        id=row["id"],
        title=row["title"],
        mode=row["mode"] or "analytics",
        user_id=row["user_id"] if "user_id" in keys else None,
        expert_id=row["expert_id"] if "expert_id" in keys else None,
        expert_context=(
            json.loads(row["expert_context_json"])
            if "expert_context_json" in keys and row["expert_context_json"] else None
        ),
        created_at=datetime.fromisoformat(row["created_at"]),
        updated_at=datetime.fromisoformat(row["updated_at"]),
        message_count=row["message_count"],
    )


def _row_to_patch(row: aiosqlite.Row) -> ManualLineagePatch:
    return ManualLineagePatch(
        id=row["id"],
        source_table=row["source_table"],
        target_table=row["target_table"],
        description=row["description"],
        tool=row["tool"],
        created_by=row["created_by"],
        created_at=row["created_at"],
        active=bool(row["active"]),
    )


def _row_to_message(row: aiosqlite.Row) -> Message:
    return Message(
        id=row["id"],
        session_id=row["session_id"],
        role=row["role"],
        content=row["content"],
        sql=row["sql"],
        chart_type=row["chart_type"],
        created_at=datetime.fromisoformat(row["created_at"]),
    )


# ── Singleton ────────────────────────────────────────────────────────────────

_store_instance: Optional[SessionStore] = None


def get_session_store():
    """
    Get the session store (auto-selects SQLite or MySQL based on config).

    - If mysql_host == "sqlite" → SQLite (local development)
    - Otherwise → MySQL (production)
    """
    global _store_instance
    if _store_instance is None:
        settings = get_settings()
        if settings.mysql_host == "sqlite":
            # Use SQLite
            _store_instance = SessionStore()
        else:
            # Use MySQL
            from backend.db.mysql_store import MySQLSessionStore
            _store_instance = MySQLSessionStore()
    return _store_instance
