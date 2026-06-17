from __future__ import annotations

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient

from backend.api import chat as chat_api
from backend.models.session import Session


class FakeSessionStore:
    def __init__(self, mode: str = "analytics") -> None:
        self.mode = mode

    async def get_session(self, session_id: str):
        return Session(id=session_id, title="demo", mode=self.mode)


class RecordingChatRuntime:
    def __init__(self) -> None:
        self.calls: list[tuple[str, str, str | None, str | None]] = []

    async def stream_chat(self, session_id: str, message: str, mode: str | None = None, user_id: str | None = None):
        self.calls.append((session_id, message, mode, user_id))
        intent = "incident" if mode == "prod_support" else "chat"
        yield f'event: done\\ndata: {{"intent": "{intent}"}}\\n\\n'


@pytest.mark.asyncio
async def test_chat_stream_uses_session_mode_for_incident(monkeypatch):
    chat_runtime = RecordingChatRuntime()
    monkeypatch.setattr(chat_api, "get_session_store", lambda: FakeSessionStore(mode="prod_support"))
    monkeypatch.setattr(chat_api, "get_chat_runtime", lambda: chat_runtime)

    app = FastAPI()
    app.include_router(chat_api.router)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/chat/stream",
            json={"session_id": "s1", "message": "线上报错怎么排查"},
        )

    assert resp.status_code == 200
    assert chat_runtime.calls == [("s1", "线上报错怎么排查", "prod_support", None)]
    assert '"intent": "incident"' in resp.text


@pytest.mark.asyncio
async def test_chat_stream_request_mode_overrides_session_mode(monkeypatch):
    chat_runtime = RecordingChatRuntime()
    monkeypatch.setattr(chat_api, "get_session_store", lambda: FakeSessionStore(mode="analytics"))
    monkeypatch.setattr(chat_api, "get_chat_runtime", lambda: chat_runtime)

    app = FastAPI()
    app.include_router(chat_api.router)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/chat/stream",
            json={"session_id": "s2", "message": "帮我排查任务失败", "mode": "prod_support"},
        )

    assert resp.status_code == 200
    assert chat_runtime.calls == [("s2", "帮我排查任务失败", "prod_support", None)]
    assert '"intent": "incident"' in resp.text
