from unittest.mock import AsyncMock

import pytest

from backend.agent.skills.lineage_skill import LineageSkill


class FakeLineageStore:
    async def search_nodes(self, query, limit=20):
        return [{"id": "sr:ads.report", "name": "ads.report", "node_type": "sr_table", "layer": "ads"}]

    async def get_upstream_lineage(self, node_id, depth=6):
        return (
            [
                {"id": "sr:ads.report", "name": "ads.report", "node_type": "sr_table", "layer": "ads"},
                {"id": "sr:dwm.source", "name": "dwm.source", "node_type": "sr_table", "layer": "dwm"},
            ],
            [{"source_id": "sr:dwm.source", "target_id": "sr:ads.report", "edge_type": "sql", "label": None}],
        )


@pytest.mark.asyncio
async def test_persisted_lineage_returns_without_llm_or_file_scan(monkeypatch):
    fake_store = FakeLineageStore()
    monkeypatch.setattr("backend.db.lineage_store.get_lineage_store", lambda: fake_store)
    llm = AsyncMock()
    skill = LineageSkill(llm=llm)

    chunks = [chunk async for chunk in skill.handle("ads.report 的上游血缘", [], "sid")]
    payload = "\n".join(chunks)

    assert "已从持久化血缘图读取" in payload
    assert "dwm.source" in payload
    llm.chat.completions.create.assert_not_awaited()
