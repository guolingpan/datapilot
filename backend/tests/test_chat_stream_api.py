from __future__ import annotations

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient

from backend.api import chat as chat_api
from backend.models.session import Session
from backend.tests.conftest import override_auth


class FakeSessionStore:
    def __init__(self, exists: bool) -> None:
        self.exists = exists

    async def get_session(self, session_id: str):
        if self.exists:
            return Session(id=session_id, title="demo", user_id="test-user")
        return None


class FakeChatRuntime:
    async def stream_chat(self, session_id: str, message: str, mode: str | None = None, user_id: str | None = None,
                          expert: bool = False, expert_id: str | None = None, expert_context: dict | None = None):
        yield 'event: thinking\ndata: {"text": "processing"}\n\n'
        yield 'event: done\ndata: {"intent": "chat"}\n\n'


@pytest.mark.asyncio
async def test_chat_stream_returns_404_when_session_not_found(monkeypatch):
    monkeypatch.setattr(chat_api, "get_session_store", lambda: FakeSessionStore(exists=False))

    app = FastAPI()
    app.include_router(chat_api.router)
    override_auth(app)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/chat/stream",
            json={"session_id": "missing", "message": "hello"},
        )

    assert resp.status_code == 404
    assert "not found" in resp.json()["detail"].lower()


@pytest.mark.asyncio
async def test_chat_stream_returns_sse_for_existing_session(monkeypatch):
    monkeypatch.setattr(chat_api, "get_session_store", lambda: FakeSessionStore(exists=True))
    monkeypatch.setattr(chat_api, "get_chat_runtime", lambda: FakeChatRuntime())

    app = FastAPI()
    app.include_router(chat_api.router)
    override_auth(app)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/chat/stream",
            json={"session_id": "s1", "message": "hello"},
        )

    assert resp.status_code == 200
    assert resp.headers["content-type"].startswith("text/event-stream")
    assert ": stream" in resp.text
    assert "event: thinking" in resp.text
    assert "event: done" in resp.text
