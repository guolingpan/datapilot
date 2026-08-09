"""
认证 API

POST /api/auth/login    — 登录，返回 access_token + 设置 refresh cookie
POST /api/auth/refresh  — 用 refresh cookie 换新 access_token
POST /api/auth/logout   — 吊销 refresh token，清除 cookie
GET  /api/auth/me       — 当前用户信息
POST /api/auth/register — 注册（仅 admin 可调用，或首次启动自动开放）
"""
from __future__ import annotations

import logging
from typing import Optional

from fastapi import APIRouter, Cookie, Depends, HTTPException, Response, status
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from jose import JWTError
from pydantic import BaseModel
from sqlalchemy.ext.asyncio import AsyncSession

from backend.core.security import (
    create_access_token,
    decode_access_token,
    generate_refresh_token,
)
from backend.config import get_settings
from backend.db.user_store import (
    authenticate_user,
    create_session,
    create_user,
    get_user_by_id,
    get_user_by_username,
    get_user_db,
    get_valid_session,
    revoke_session,
)

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/api/auth", tags=["auth"])

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/api/auth/login", auto_error=False)

REFRESH_COOKIE = "refresh_token"
REFRESH_COOKIE_MAX_AGE = 7 * 24 * 3600  # 7 天（秒）


# ── Pydantic schemas ──────────────────────────────────────────────────────────

class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: dict


class RegisterRequest(BaseModel):
    username: str
    password: str
    email: Optional[str] = None
    role: str = "user"


# ── 依赖注入：解析当前用户 ────────────────────────────────────────────────────

async def get_current_user(token: str = Depends(oauth2_scheme)) -> dict:
    """
    FastAPI 依赖：从 Authorization: Bearer <token> 解析用户信息。
    供 chat/lineage 等现有 API 使用。
    """
    if not token:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="未登录或 token 已过期",
            headers={"WWW-Authenticate": "Bearer"},
        )
    try:
        payload = decode_access_token(token)
    except JWTError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="token 无效或已过期",
            headers={"WWW-Authenticate": "Bearer"},
        )
    async with get_user_db().get_session() as session:
        user = await get_user_by_id(session, payload["sub"])
        if not user or not user.is_active or int(payload.get("ver", 0)) != int(user.token_version or 0):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="账号已禁用或登录状态已失效",
                headers={"WWW-Authenticate": "Bearer"},
            )
        return {
            "user_id": user.id,
            "username": user.username,
            "role": user.role,
        }


async def get_current_user_optional(token: str = Depends(oauth2_scheme)) -> Optional[dict]:
    """可选认证：未登录时返回 None（过渡期兼容，后期改为强制）。"""
    if not token:
        return None
    try:
        return await get_current_user(token)
    except (JWTError, HTTPException):
        return None


async def require_admin(current_user: dict = Depends(get_current_user)) -> dict:
    if current_user["role"] != "admin":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="需要管理员权限")
    return current_user


# ── 辅助：获取 DB session ─────────────────────────────────────────────────────

async def _db_session() -> AsyncSession:
    async with get_user_db().get_session() as session:
        yield session


# ── 路由 ──────────────────────────────────────────────────────────────────────

@router.post("/login", response_model=TokenResponse)
async def login(
    response: Response,
    form_data: OAuth2PasswordRequestForm = Depends(),
):
    """用户名 + 密码登录。"""
    async with get_user_db().get_session() as session:
        user = await authenticate_user(session, form_data.username, form_data.password)
        if not user:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="用户名或密码错误",
            )

        access_token = create_access_token(
            user_id=user.id,
            username=user.username,
            role=user.role,
            token_version=user.token_version,
        )
        refresh_token_plain = generate_refresh_token()
        await create_session(session, user.id, refresh_token_plain)

    # cookie 格式："{user_id}|{token}"，方便 refresh 接口快速定位用户
    cookie_value = f"{user.id}|{refresh_token_plain}"
    response.set_cookie(
        key=REFRESH_COOKIE,
        value=cookie_value,
        max_age=REFRESH_COOKIE_MAX_AGE,
        httponly=True,
        samesite="lax",
        secure=get_settings().cookie_secure,
    )
    return TokenResponse(access_token=access_token, user=user.to_dict())


@router.post("/refresh", response_model=TokenResponse)
async def refresh(
    response: Response,
    refresh_token: Optional[str] = Cookie(default=None, alias=REFRESH_COOKIE),
):
    """用 refresh cookie 换新 access_token。"""
    if not refresh_token:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="refresh token 不存在")

    # refresh token 格式：{user_id}:{token}
    # 我们通过遍历数据库验证（用户量小时可接受），大规模可改为在 token 中编码 user_id
    # 这里在 cookie 中额外存 user_id 以便快速查找
    # 实际实现：在 cookie 中存 session_id + token，或前端额外传 user_id header
    # 简化方案：把 user_id 编码进 refresh token（用 | 分隔）
    parts = refresh_token.split("|", 1)
    if len(parts) != 2:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="refresh token 格式错误")

    user_id, token_value = parts

    async with get_user_db().get_session() as session:
        us = await get_valid_session(session, user_id, token_value)
        if not us:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="refresh token 已过期或无效")

        user = await get_user_by_id(session, user_id)
        if not user or not user.is_active:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="用户不存在或已禁用")

        # 轮换 refresh token（旧的吊销，签发新的）
        await revoke_session(session, us.id)
        new_refresh_plain = generate_refresh_token()
        await create_session(session, user.id, new_refresh_plain)
        access_token = create_access_token(
            user.id, user.username, user.role, token_version=user.token_version
        )

    new_cookie = f"{user_id}|{new_refresh_plain}"
    response.set_cookie(
        key=REFRESH_COOKIE,
        value=new_cookie,
        max_age=REFRESH_COOKIE_MAX_AGE,
        httponly=True,
        samesite="lax",
        secure=get_settings().cookie_secure,
    )
    return TokenResponse(access_token=access_token, user=user.to_dict())


@router.post("/logout")
async def logout(
    response: Response,
    current_user: dict = Depends(get_current_user),
    refresh_token: Optional[str] = Cookie(default=None, alias=REFRESH_COOKIE),
):
    """登出：吊销当前 refresh token，清除 cookie。"""
    if refresh_token:
        parts = refresh_token.split("|", 1)
        if len(parts) == 2:
            user_id, token_value = parts
            async with get_user_db().get_session() as session:
                us = await get_valid_session(session, user_id, token_value)
                if us:
                    await revoke_session(session, us.id)

    response.delete_cookie(key=REFRESH_COOKIE, samesite="lax")
    return {"message": "已退出登录"}


@router.get("/me")
async def me(current_user: dict = Depends(get_current_user)):
    """获取当前登录用户信息。"""
    async with get_user_db().get_session() as session:
        user = await get_user_by_id(session, current_user["user_id"])
        if not user:
            raise HTTPException(status_code=404, detail="用户不存在")
        return user.to_dict()


@router.post("/register", status_code=status.HTTP_201_CREATED)
async def register(
    req: RegisterRequest,
    current_user: dict = Depends(get_current_user),
):
    """
    注册新用户（需要 admin 权限）。
    首次部署请使用 scripts/create_admin.py 创建管理员账号。
    """
    if current_user["role"] != "admin":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="需要管理员权限")

    async with get_user_db().get_session() as session:
        existing = await get_user_by_username(session, req.username)
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=f"用户名 '{req.username}' 已存在",
            )
        user = await create_user(
            session,
            username=req.username,
            password=req.password,
            email=req.email,
            role=req.role,
        )
        return {"message": "用户创建成功", "user": user.to_dict()}
