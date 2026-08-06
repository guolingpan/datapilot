from __future__ import annotations

from datetime import datetime

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient

from backend.api import sessions as sessions_api
from backend.models.session import Session
from backend.tests.conftest import override_auth


class FakeSessionStore:
    def __init__(self) -> None:
        self.sessions: dict[str, Session] = {}

    async def list_sessions(self, limit: int = 50, offset: int = 0, user_id: str | None = None):
        items = sorted(self.sessions.values(), key=lambda s: s.updated_at, reverse=True)
        return items[offset: offset + limit]

    async def count_sessions(self, user_id: str | None = None) -> int:
        return len(self.sessions)

    async def create_session(self, title: str = "新对话", mode: str = "analytics", user_id: str | None = None,
                             expert_id: str | None = None, expert_context: dict | None = None) -> Session:
        session = Session(title=title, mode=mode, user_id=user_id, expert_id=expert_id, expert_context=expert_context)
        self.sessions[session.id] = session
        return session

    async def get_session(self, session_id: str):
        return self.sessions.get(session_id)

    async def update_session(self, session_id: str, title: str | None = None, mode: str | None = None,
                             expert_id: str | None = None, expert_context: dict | None = None) -> None:
        session = self.sessions[session_id]
        if title is not None:
            session.title = title
        if mode is not None:
            session.mode = mode
        if expert_id is not None:
            session.expert_id = expert_id
        if expert_context is not None:
            session.expert_context = expert_context
        session.updated_at = datetime.now()


@pytest.mark.asyncio
async def test_sessions_create_and_update_mode(monkeypatch):
    store = FakeSessionStore()
    monkeypatch.setattr(sessions_api, "get_session_store", lambda: store)

    app = FastAPI()
    app.include_router(sessions_api.router)
    override_auth(app)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        create_resp = await client.post(
            "/api/sessions",
            json={"title": "prod", "mode": "prod_support"},
        )
        assert create_resp.status_code == 201
        created = create_resp.json()
        assert created["mode"] == "prod_support"

        sid = created["id"]

        patch_resp = await client.patch(
            f"/api/sessions/{sid}",
            json={"mode": "analytics"},
        )
        assert patch_resp.status_code == 200
        assert patch_resp.json()["mode"] == "analytics"

        get_resp = await client.get(f"/api/sessions/{sid}")
        assert get_resp.status_code == 200
        assert get_resp.json()["mode"] == "analytics"
