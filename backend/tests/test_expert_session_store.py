import pytest

from backend.db.session_store import SessionStore


@pytest.mark.asyncio
async def test_sqlite_expert_session_round_trip(tmp_path):
    store = SessionStore(str(tmp_path / "sessions.db"))
    await store.init()
    created = await store.create_session(
        expert_id="starrocks_dwm",
        expert_context={"node_id": "sr-dwm", "layer": "DWM"},
    )

    loaded = await store.get_session(created.id)

    assert loaded is not None
    assert loaded.expert_id == "starrocks_dwm"
    assert loaded.expert_context == {"node_id": "sr-dwm", "layer": "DWM"}
