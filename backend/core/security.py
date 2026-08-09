"""
JWT + 密码哈希工具

access_token:  15 分钟有效，存于前端 localStorage
refresh_token: 7 天有效，存于 httpOnly Cookie
"""
from __future__ import annotations

import hashlib
import os
import secrets
from datetime import datetime, timedelta, timezone
from typing import Optional

import bcrypt
from jose import JWTError, jwt

# ── 配置 ──────────────────────────────────────────────────────────────────────
# 生产环境必须在 .env 中设置 JWT_SECRET_KEY（至少 32 字节随机字符串）
# 未设置时自动生成随机密钥（警告：重启后所有已签发 token 失效）
SECRET_KEY: str = os.environ.get("JWT_SECRET_KEY", "")
if not SECRET_KEY:
    import warnings as _warnings
    SECRET_KEY = secrets.token_hex(32)
    _warnings.warn(
        "JWT_SECRET_KEY 未配置，已自动生成随机密钥。"
        "重启后所有已签发的 token 将失效！请在 .env 中设置 JWT_SECRET_KEY。",
        stacklevel=2,
    )
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 15
REFRESH_TOKEN_EXPIRE_DAYS = 7


# ── 密码（bcrypt 直接调用，避免 passlib 兼容问题）────────────────────────────

def hash_password(plain: str) -> str:
    return bcrypt.hashpw(plain.encode(), bcrypt.gensalt()).decode()


def verify_password(plain: str, hashed: str) -> bool:
    try:
        return bcrypt.checkpw(plain.encode(), hashed.encode())
    except Exception:
        return False


# ── Access Token ──────────────────────────────────────────────────────────────

def create_access_token(
    user_id: str,
    username: str,
    role: str,
    token_version: int = 0,
    expires_delta: Optional[timedelta] = None,
) -> str:
    expire = datetime.now(timezone.utc) + (
        expires_delta or timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    )
    payload = {
        "sub": user_id,
        "username": username,
        "role": role,
        "ver": token_version,
        "exp": expire,
        "type": "access",
    }
    return jwt.encode(payload, SECRET_KEY, algorithm=ALGORITHM)


def decode_access_token(token: str) -> dict:
    """
    解码并验证 access token。
    抛出 JWTError（过期或签名无效）。
    """
    payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
    if payload.get("type") != "access":
        raise JWTError("Not an access token")
    return payload


# ── Refresh Token ─────────────────────────────────────────────────────────────

def generate_refresh_token() -> str:
    """生成 64 字节随机 refresh token（明文，存 hash 到数据库）。"""
    return secrets.token_urlsafe(64)


def hash_refresh_token(token: str) -> str:
    """对 refresh token 做单向哈希后存库，防止库泄露可直接用。"""
    return hashlib.sha256(token.encode()).hexdigest()


def verify_refresh_token(plain: str, hashed: str) -> bool:
    return hashlib.sha256(plain.encode()).hexdigest() == hashed


def refresh_token_expire() -> datetime:
    return datetime.now(timezone.utc) + timedelta(days=REFRESH_TOKEN_EXPIRE_DAYS)
