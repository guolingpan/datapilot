"""
Shared pytest fixtures for backend tests.

Provides a fake authenticated user + helper to override the JWT dependency,
so API tests don't need a real user database.
"""
from __future__ import annotations

from fastapi import FastAPI

from backend.api.auth import get_current_user, get_current_user_optional

# 统一的测试用户，供需要认证的 API 测试使用
FAKE_USER = {"user_id": "test-user", "username": "tester", "role": "admin"}


def override_auth(app: FastAPI, user: dict | None = None) -> None:
    """
    Override both auth dependencies with a fixed user.

    Args:
        app: FastAPI app under test
        user: user dict to inject (defaults to FAKE_USER)
    """
    u = user or FAKE_USER

    async def _fake_user():
        return u

    async def _fake_user_optional():
        return u

    app.dependency_overrides[get_current_user] = _fake_user
    app.dependency_overrides[get_current_user_optional] = _fake_user_optional
