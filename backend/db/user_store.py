"""
用户系统数据模型与 CRUD

表：
  users         — 账号信息
  user_sessions — refresh_token 管理（支持踢人下线）
"""
from __future__ import annotations

import logging
from datetime import datetime, timezone
from typing import Optional
from uuid import uuid4

from sqlalchemy import (
    Boolean, Column, DateTime, Enum, Integer, String, Text, text,
    select, delete,
)
from sqlalchemy.ext.asyncio import (
    AsyncSession, async_sessionmaker, create_async_engine,
)
from sqlalchemy.orm import DeclarativeBase

from backend.core.security import (
    hash_password, verify_password,
    hash_refresh_token, verify_refresh_token,
    refresh_token_expire,
)

logger = logging.getLogger(__name__)


# ── ORM Base ──────────────────────────────────────────────────────────────────

class UserBase(DeclarativeBase):
    pass


class User(UserBase):
    __tablename__ = "users"

    id            = Column(String(36), primary_key=True, default=lambda: str(uuid4()))
    username      = Column(String(50),  unique=True, nullable=False, index=True)
    email         = Column(String(100), unique=True, nullable=True)
    password_hash = Column(String(255), nullable=False)
    role          = Column(Enum("admin", "user", name="user_role_enum"), default="user", nullable=False)
    is_active     = Column(Boolean, default=True, nullable=False)
    token_version = Column(Integer, default=0, nullable=False)
    created_at    = Column(DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)
    updated_at    = Column(DateTime, default=lambda: datetime.now(timezone.utc),
                           onupdate=lambda: datetime.now(timezone.utc), nullable=False)

    def to_dict(self) -> dict:
        return {
            "id": self.id,
            "username": self.username,
            "email": self.email,
            "role": self.role,
            "is_active": self.is_active,
            "token_version": self.token_version,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }


class UserSession(UserBase):
    __tablename__ = "user_sessions"

    id                 = Column(String(36), primary_key=True, default=lambda: str(uuid4()))
    user_id            = Column(String(36), nullable=False, index=True)
    refresh_token_hash = Column(Text, nullable=False)
    expires_at         = Column(DateTime, nullable=False)
    created_at         = Column(DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)
    is_revoked         = Column(Boolean, default=False, nullable=False)


# ── DB Manager ────────────────────────────────────────────────────────────────

class UserDatabaseManager:
    def __init__(self, db_url: str):
        self.db_url = db_url
        self.engine = None
        self.SessionLocal: Optional[async_sessionmaker] = None

    async def initialize(self):
        is_sqlite = self.db_url.startswith("sqlite")
        kwargs = {"echo": False}
        if not is_sqlite:
            kwargs.update({"pool_size": 10, "max_overflow": 5, "pool_pre_ping": True})
        self.engine = create_async_engine(self.db_url, **kwargs)
        self.SessionLocal = async_sessionmaker(
            self.engine, class_=AsyncSession, expire_on_commit=False
        )
        async with self.engine.begin() as conn:
            await conn.run_sync(UserBase.metadata.create_all)
            await conn.execute(text("""
                CREATE TABLE IF NOT EXISTS app_schema_migrations (
                    component VARCHAR(64) NOT NULL,
                    version INTEGER NOT NULL,
                    applied_at VARCHAR(40) NOT NULL,
                    PRIMARY KEY (component, version)
                )
            """))
            # Compatibility migration for installations created before forced
            # access-token revocation was introduced.
            try:
                await conn.execute(text(
                    "ALTER TABLE users ADD COLUMN token_version INTEGER NOT NULL DEFAULT 0"
                ))
            except Exception:
                pass
            dialect = self.engine.dialect.name
            insert_prefix = "INSERT OR IGNORE" if dialect == "sqlite" else "INSERT IGNORE"
            await conn.execute(text(
                f"{insert_prefix} INTO app_schema_migrations(component, version, applied_at) "
                "VALUES (:component, :version, :applied_at)"
            ), {
                "component": "user_store",
                "version": 2,
                "applied_at": datetime.now(timezone.utc).isoformat(),
            })
        logger.info("User database initialized")

    def get_session(self) -> AsyncSession:
        if not self.SessionLocal:
            raise RuntimeError("UserDatabaseManager not initialized")
        return self.SessionLocal()


_user_db: Optional[UserDatabaseManager] = None


def get_user_db() -> UserDatabaseManager:
    global _user_db
    if not _user_db:
        import os
        from backend.config import get_settings
        s = get_settings()
        if s.mysql_host == "sqlite":
            db_path = os.path.join(os.path.dirname(s.session_db_path), "users.db")
            url = f"sqlite+aiosqlite:///{db_path}"
        else:
            url = f"mysql+aiomysql://{s.mysql_user}:{s.mysql_password}@{s.mysql_host}:{s.mysql_port}/{s.mysql_database}"
        _user_db = UserDatabaseManager(url)
    return _user_db


# ── CRUD ─────────────────────────────────────────────────────────────────────

async def get_user_by_username(session: AsyncSession, username: str) -> Optional[User]:
    result = await session.execute(select(User).where(User.username == username))
    return result.scalar_one_or_none()


async def get_user_by_id(session: AsyncSession, user_id: str) -> Optional[User]:
    result = await session.execute(select(User).where(User.id == user_id))
    return result.scalar_one_or_none()


async def create_user(
    session: AsyncSession,
    username: str,
    password: str,
    email: Optional[str] = None,
    role: str = "user",
) -> User:
    user = User(
        id=str(uuid4()),
        username=username,
        email=email,
        password_hash=hash_password(password),
        role=role,
    )
    session.add(user)
    await session.commit()
    await session.refresh(user)
    return user


async def authenticate_user(
    session: AsyncSession,
    username: str,
    password: str,
) -> Optional[User]:
    user = await get_user_by_username(session, username)
    if not user or not user.is_active:
        return None
    if not verify_password(password, user.password_hash):
        return None
    return user


# ── Session（refresh token）管理 ──────────────────────────────────────────────

async def create_session(
    session: AsyncSession,
    user_id: str,
    refresh_token_plain: str,
) -> UserSession:
    us = UserSession(
        id=str(uuid4()),
        user_id=user_id,
        refresh_token_hash=hash_refresh_token(refresh_token_plain),
        expires_at=refresh_token_expire(),
    )
    session.add(us)
    await session.commit()
    return us


async def get_valid_session(
    session: AsyncSession,
    user_id: str,
    refresh_token_plain: str,
) -> Optional[UserSession]:
    """找到未吊销、未过期且 token 匹配的 session。"""
    now = datetime.now(timezone.utc)
    result = await session.execute(
        select(UserSession).where(
            UserSession.user_id == user_id,
            UserSession.is_revoked == False,
            UserSession.expires_at > now,
        )
    )
    for us in result.scalars():
        if verify_refresh_token(refresh_token_plain, us.refresh_token_hash):
            return us
    return None


async def revoke_session(session: AsyncSession, session_id: str) -> None:
    result = await session.execute(
        select(UserSession).where(UserSession.id == session_id)
    )
    us = result.scalar_one_or_none()
    if us:
        us.is_revoked = True
        await session.commit()


async def revoke_all_user_sessions(session: AsyncSession, user_id: str) -> None:
    """Force logout: revoke refresh tokens and invalidate access tokens."""
    result = await session.execute(
        select(UserSession).where(
            UserSession.user_id == user_id,
            UserSession.is_revoked == False,
        )
    )
    for us in result.scalars():
        us.is_revoked = True
    user = await get_user_by_id(session, user_id)
    if user:
        user.token_version = int(user.token_version or 0) + 1
    await session.commit()


async def cleanup_expired_sessions(session: AsyncSession) -> int:
    """删除已过期的 session 记录（定期维护用）。"""
    now = datetime.now(timezone.utc)
    result = await session.execute(
        delete(UserSession).where(UserSession.expires_at < now)
    )
    await session.commit()
    return result.rowcount
