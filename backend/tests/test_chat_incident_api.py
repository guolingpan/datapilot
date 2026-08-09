from __future__ import annotations

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient

from backend.api import chat as chat_api
from backend.models.session import Session
from backend.tests.conftest import override_auth


class FakeSessionStore:
    def __init__(self, mode: str = "analytics") -> None:
        self.mode = mode

    async def get_session(self, session_id: str):
        return Session(id=session_id, title="demo", mode=self.mode, user_id="test-user")


class RecordingChatRuntime:
    def __init__(self) -> None:
        self.calls: list[tuple[str, str, str | None, str | None]] = []
        self.expert_calls: list[tuple[bool, str | None, dict | None]] = []

    async def stream_chat(self, session_id: str, message: str, mode: str | None = None, user_id: str | None = None,
                          expert: bool = False, expert_id: str | None = None, expert_context: dict | None = None):
        self.calls.append((session_id, message, mode, user_id))
        self.expert_calls.append((expert, expert_id, expert_context))
        intent = "incident" if mode == "prod_support" else "chat"
        yield f'event: done\\ndata: {{"intent": "{intent}"}}\\n\\n'


@pytest.mark.asyncio
async def test_chat_stream_uses_session_mode_for_incident(monkeypatch):
    chat_runtime = RecordingChatRuntime()
    monkeypatch.setattr(chat_api, "get_session_store", lambda: FakeSessionStore(mode="prod_support"))
    monkeypatch.setattr(chat_api, "get_chat_runtime", lambda: chat_runtime)

    app = FastAPI()
    app.include_router(chat_api.router)
    override_auth(app)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/chat/stream",
            json={"session_id": "s1", "message": "线上报错怎么排查"},
        )

    assert resp.status_code == 200
    assert chat_runtime.calls == [("s1", "线上报错怎么排查", "prod_support", "test-user")]
    assert '"intent": "incident"' in resp.text


@pytest.mark.asyncio
async def test_chat_restores_expert_identity_from_session(monkeypatch):
    chat_runtime = RecordingChatRuntime()

    class ExpertStore:
        async def get_session(self, session_id: str):
            return Session(id=session_id, user_id="test-user", expert_id="starrocks_dwm", expert_context={"node_id": "sr-dwm"})

    monkeypatch.setattr(chat_api, "get_session_store", lambda: ExpertStore())
    monkeypatch.setattr(chat_api, "get_chat_runtime", lambda: chat_runtime)
    app = FastAPI()
    app.include_router(chat_api.router)
    override_auth(app)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.post("/api/chat/stream", json={
            "session_id": "expert-session", "message": "有哪些表？",
        })

    assert response.status_code == 200
    assert chat_runtime.expert_calls == [(False, "starrocks_dwm", {"node_id": "sr-dwm"})]


@pytest.mark.asyncio
async def test_chat_stream_request_mode_overrides_session_mode(monkeypatch):
    chat_runtime = RecordingChatRuntime()
    monkeypatch.setattr(chat_api, "get_session_store", lambda: FakeSessionStore(mode="analytics"))
    monkeypatch.setattr(chat_api, "get_chat_runtime", lambda: chat_runtime)

    app = FastAPI()
    app.include_router(chat_api.router)
    override_auth(app)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/chat/stream",
            json={"session_id": "s2", "message": "帮我排查任务失败", "mode": "prod_support"},
        )

    assert resp.status_code == 200
    assert chat_runtime.calls == [("s2", "帮我排查任务失败", "prod_support", "test-user")]
    assert '"intent": "incident"' in resp.text
