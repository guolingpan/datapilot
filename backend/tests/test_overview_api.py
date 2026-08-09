"""
overview API 测试：
- /api/overview/summary 结构与 data/overview.json 一致
- mtime 变化时重新加载（缓存刷新）
- overview.json 缺失时优雅降级（不 500）
"""
from __future__ import annotations

import json
import os

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient

from backend.api import overview as ov
from backend.tests.conftest import override_auth


@pytest.fixture(autouse=True)
def _reset_cache():
    """每个用例前后清空模块级缓存，避免相互污染。"""
    ov._overview_cache = None
    ov._overview_mtime = 0.0
    ov._layers_cache = None
    ov._layers_mtime = 0.0
    yield
    ov._overview_cache = None
    ov._overview_mtime = 0.0
    ov._layers_cache = None
    ov._layers_mtime = 0.0


@pytest.mark.asyncio
async def test_summary_shape_matches_data_file():
    app = FastAPI()
    app.include_router(ov.router)
    override_auth(app)
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.get("/api/overview/summary")
    assert resp.status_code == 200
    data = resp.json()

    with open(ov._OVERVIEW_PATH, encoding="utf-8") as f:
        src_cfg = json.load(f)

    # 结构完整
    for key in ["layers", "flink", "kafka", "dolphin", "mysql", "spark", "hive", "starrocks"]:
        assert key in data
    # 分层：SRC 固定 + 6 个数仓层
    assert len(data["layers"]) == 7
    assert data["layers"][0]["name"] == "src"
    assert data["layers"][0]["tables"] == src_cfg["src_tables"]
    # flink / kafka 计数与数据文件一致
    assert data["flink"]["job_count"] == len(src_cfg["flink"]["jobs"])
    assert data["flink"]["platform"] == src_cfg["flink"]["platform"]
    assert data["kafka"]["topic_count"] == len(src_cfg["kafka"]["topics"])
    assert data["kafka"]["cluster"] == src_cfg["kafka"]["cluster"]


@pytest.mark.asyncio
async def test_expert_registry_endpoint():
    app = FastAPI()
    app.include_router(ov.router)
    override_auth(app)
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.get("/api/overview/experts")
    assert resp.status_code == 200
    experts = resp.json()["experts"]
    dwm = next(item for item in experts if item["id"] == "starrocks_dwm")
    assert "schema" in dwm["preferred_intents"]
    assert any("主题域" in item for item in dwm["scope"])


def test_load_overview_caches_and_reloads_on_mtime(tmp_path, monkeypatch):
    cfg_file = tmp_path / "overview.json"
    cfg_file.write_text(json.dumps({"src_tables": ["a.b"]}), encoding="utf-8")
    monkeypatch.setattr(ov, "_OVERVIEW_PATH", str(cfg_file))

    first = ov._load_overview()
    assert first["src_tables"] == ["a.b"]
    assert ov._load_overview() is first  # 缓存命中（同一对象）

    # 修改内容并强制推进 mtime
    cfg_file.write_text(json.dumps({"src_tables": ["c.d"]}), encoding="utf-8")
    st = os.stat(cfg_file)
    os.utime(cfg_file, (st.st_atime, st.st_mtime + 5))

    second = ov._load_overview()
    assert second is not first
    assert second["src_tables"] == ["c.d"]


def test_missing_overview_json_degrades(tmp_path, monkeypatch):
    monkeypatch.setattr(ov, "_OVERVIEW_PATH", str(tmp_path / "nope.json"))
    assert ov._load_overview() == {}
