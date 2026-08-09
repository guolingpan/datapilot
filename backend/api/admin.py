"""
管理员 API

GET    /api/admin/users              — 用户列表
POST   /api/admin/users              — 创建用户（等同 register）
PATCH  /api/admin/users/{user_id}    — 修改角色 / 启用禁用
DELETE /api/admin/users/{user_id}    — 删除用户
POST   /api/admin/users/{user_id}/kick — 踢人下线（吊销所有 refresh token）
"""
from __future__ import annotations

from typing import Optional
from fastapi import APIRouter, HTTPException, status
from pydantic import BaseModel
from sqlalchemy import select

from backend.api.auth import require_admin
from fastapi import Depends
from backend.db.user_store import (
    User, get_user_db,
    create_user, get_user_by_id,
    revoke_all_user_sessions,
)

router = APIRouter(prefix="/api/admin", tags=["admin"])


class UserUpdateRequest(BaseModel):
    role: Optional[str] = None        # "admin" | "user"
    is_active: Optional[bool] = None


class CreateUserRequest(BaseModel):
    username: str
    password: str
    email: Optional[str] = None
    role: str = "user"


@router.get("/users")
async def list_users(_: dict = Depends(require_admin)):
    async with get_user_db().get_session() as session:
        result = await session.execute(select(User).order_by(User.created_at))
        users = result.scalars().all()
        return {"users": [u.to_dict() for u in users], "total": len(users)}


@router.post("/users", status_code=status.HTTP_201_CREATED)
async def admin_create_user(
    req: CreateUserRequest,
    _: dict = Depends(require_admin),
):
    async with get_user_db().get_session() as session:
        from backend.db.user_store import get_user_by_username
        existing = await get_user_by_username(session, req.username)
        if existing:
            raise HTTPException(status_code=409, detail=f"用户名 '{req.username}' 已存在")
        user = await create_user(session, req.username, req.password, req.email, req.role)
        return {"message": "用户创建成功", "user": user.to_dict()}


@router.patch("/users/{user_id}")
async def update_user(
    user_id: str,
    req: UserUpdateRequest,
    current_admin: dict = Depends(require_admin),
):
    if user_id == current_admin["user_id"] and req.is_active is False:
        raise HTTPException(status_code=400, detail="不能禁用自己的账号")

    async with get_user_db().get_session() as session:
        user = await get_user_by_id(session, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="用户不存在")
        if req.role is not None:
            if req.role not in ("admin", "user"):
                raise HTTPException(status_code=400, detail="role 只能是 admin 或 user")
            user.role = req.role
            user.token_version = int(user.token_version or 0) + 1
        if req.is_active is not None:
            user.is_active = req.is_active
            user.token_version = int(user.token_version or 0) + 1
        await session.commit()
        await session.refresh(user)
        return {"message": "更新成功", "user": user.to_dict()}


@router.delete("/users/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_user(
    user_id: str,
    current_admin: dict = Depends(require_admin),
):
    if user_id == current_admin["user_id"]:
        raise HTTPException(status_code=400, detail="不能删除自己的账号")

    async with get_user_db().get_session() as session:
        user = await get_user_by_id(session, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="用户不存在")
        await revoke_all_user_sessions(session, user_id)
        await session.delete(user)
        await session.commit()


@router.post("/users/{user_id}/kick")
async def kick_user(
    user_id: str,
    current_admin: dict = Depends(require_admin),
):
    """踢人下线：吊销该用户所有 refresh token，强制重新登录。"""
    async with get_user_db().get_session() as session:
        user = await get_user_by_id(session, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="用户不存在")
        await revoke_all_user_sessions(session, user_id)
        return {"message": f"用户 '{user.username}' 已被踢下线"}
