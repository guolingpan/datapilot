from __future__ import annotations

from datetime import datetime

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient

from backend.api import sessions as sessions_api
from backend.models.session import Message, Session
from backend.tests.conftest import FAKE_USER, override_auth


class FakeSessionStore:
    def __init__(self) -> None:
        self.sessions: dict[str, Session] = {}
        self.messages: dict[str, list[Message]] = {}

    async def list_sessions(self, limit: int = 50, offset: int = 0, user_id: str | None = None):
        items = sorted(self.sessions.values(), key=lambda s: s.updated_at, reverse=True)
        return items[offset: offset + limit]

    async def count_sessions(self, user_id: str | None = None) -> int:
        return len(self.sessions)

    async def create_session(self, title: str = "新对话", mode: str = "analytics", user_id: str | None = None,
                             expert_id: str | None = None, expert_context: dict | None = None) -> Session:
        session = Session(title=title, mode=mode, user_id=user_id, expert_id=expert_id, expert_context=expert_context)
        self.sessions[session.id] = session
        self.messages.setdefault(session.id, [])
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

    async def delete_session(self, session_id: str) -> bool:
        existed = session_id in self.sessions
        if existed:
            self.sessions.pop(session_id, None)
            self.messages.pop(session_id, None)
        return existed

    async def get_messages(self, session_id: str, limit: int = 100, offset: int = 0):
        rows = self.messages.get(session_id, [])
        return rows[offset: offset + limit]

    async def count_messages(self, session_id: str) -> int:
        return len(self.messages.get(session_id, []))


@pytest.mark.asyncio
async def test_sessions_crud_and_not_found(monkeypatch):
    store = FakeSessionStore()
    monkeypatch.setattr(sessions_api, "get_session_store", lambda: store)

    app = FastAPI()
    app.include_router(sessions_api.router)
    override_auth(app)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        create_resp = await client.post("/api/sessions", json={"title": "demo"})
        assert create_resp.status_code == 201
        created = create_resp.json()
        session_id = created["id"]
        assert created["title"] == "demo"

        list_resp = await client.get("/api/sessions")
        assert list_resp.status_code == 200
        payload = list_resp.json()
        assert payload["total"] == 1
        assert payload["sessions"][0]["id"] == session_id

        get_resp = await client.get(f"/api/sessions/{session_id}")
        assert get_resp.status_code == 200
        assert get_resp.json()["id"] == session_id

        store.messages[session_id].append(
            Message(session_id=session_id, role="user", content="hello")
        )

        patch_resp = await client.patch(f"/api/sessions/{session_id}", json={"title": "renamed"})
        assert patch_resp.status_code == 200
        assert patch_resp.json()["title"] == "renamed"

        messages_resp = await client.get(f"/api/sessions/{session_id}/messages")
        assert messages_resp.status_code == 200
        assert messages_resp.json()["total"] == 1
        assert messages_resp.json()["messages"][0]["content"] == "hello"

        delete_resp = await client.delete(f"/api/sessions/{session_id}")
        assert delete_resp.status_code == 204

        not_found_resp = await client.get(f"/api/sessions/{session_id}")
        assert not_found_resp.status_code == 404
        assert not_found_resp.json()["detail"] == "Session not found"


@pytest.mark.asyncio
async def test_create_expert_session_persists_identity_and_context(monkeypatch):
    store = FakeSessionStore()
    monkeypatch.setattr(sessions_api, "get_session_store", lambda: store)
    app = FastAPI()
    app.include_router(sessions_api.router)
    override_auth(app)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.post("/api/sessions", json={
            "title": "DWM专家",
            "expert_id": "starrocks_dwm",
            "expert_context": {"node_id": "sr-dwm", "domain_title": "DWM 汇总层"},
        })

    assert response.status_code == 201
    assert response.json()["expert_id"] == "starrocks_dwm"
    assert response.json()["expert_context"]["node_id"] == "sr-dwm"
