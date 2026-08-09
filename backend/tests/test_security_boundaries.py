from fastapi import FastAPI
from fastapi.testclient import TestClient

from backend.api import agent_memory, chat, lineage
from backend.api.auth import get_current_user
from backend.models.session import Session


def test_memory_user_is_bound_to_jwt_identity():
    user = {"user_id": "u1", "username": "one", "role": "user"}
    assert agent_memory._authorized_user_id(user, "u1") == "u1"
    try:
        agent_memory._authorized_user_id(user, "u2")
        assert False, "cross-user access must fail"
    except Exception as exc:
        assert getattr(exc, "status_code", None) == 403


def test_memory_admin_may_explicitly_inspect_user():
    admin = {"user_id": "admin", "username": "root", "role": "admin"}
    assert agent_memory._authorized_user_id(admin, "u2") == "u2"


def test_lineage_read_requires_authentication():
    app = FastAPI()
    app.include_router(lineage.router)
    response = TestClient(app).get("/api/lineage/graph/search", params={"q": "x"})
    assert response.status_code == 401


def test_lineage_patch_requires_admin():
    app = FastAPI()
    app.include_router(lineage.router)
    app.dependency_overrides[get_current_user] = lambda: {
        "user_id": "u1", "username": "one", "role": "user",
    }
    response = TestClient(app).post("/api/lineage/patches", json={
        "source_table": "dwd.a", "target_table": "dwm.b",
    })
    assert response.status_code == 403


def test_chat_rejects_session_owned_by_another_user(monkeypatch):
    class Store:
        async def get_session(self, session_id):
            return Session(id=session_id, user_id="u2")

    monkeypatch.setattr(chat, "get_session_store", lambda: Store())
    app = FastAPI()
    app.include_router(chat.router)
    app.dependency_overrides[get_current_user] = lambda: {
        "user_id": "u1", "username": "one", "role": "user",
    }
    response = TestClient(app).post("/api/chat/stream", json={
        "session_id": "s1", "message": "hello",
    })
    assert response.status_code == 403
