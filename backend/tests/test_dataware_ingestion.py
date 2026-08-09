from __future__ import annotations

import json
from pathlib import Path

from backend.ingestion.dataware.scanner import scan_sources
from backend.ingestion.dataware.secret_detector import contains_suspected_secret
from backend.ingestion.dataware.snapshot_builder import DatawareSnapshotBuilder


def test_secret_detector_ignores_env_placeholders_and_rejects_values():
    assert not contains_suspected_secret("password=${WAREHOUSE_PASSWORD}")
    assert contains_suspected_secret("password=plain-text-password")


def test_scanner_uses_allowlist_and_excludes_build_dirs(tmp_path: Path):
    (tmp_path / "realtimedatawarehouse").mkdir()
    (tmp_path / "realtimedatawarehouse" / "ok.sql").write_text("select 1", encoding="utf-8")
    (tmp_path / "realtimedatawarehouse" / "ignore.ini").write_text("x=1", encoding="utf-8")
    (tmp_path / "realtimedatawarehouse" / "target").mkdir()
    (tmp_path / "realtimedatawarehouse" / "target" / "bad.sql").write_text("select 2", encoding="utf-8")
    sources = scan_sources(tmp_path)
    assert [source.path for _, source in sources] == ["realtimedatawarehouse/ok.sql"]


def test_snapshot_is_structured_and_excludes_source_bodies(tmp_path: Path):
    source = tmp_path / "source"
    output = tmp_path / "output"
    repo = source / "realtimedatawarehouse"
    repo.mkdir(parents=True)
    sql_body = "insert into dwm.target select * from dwd.source"
    (repo / "task.sql").write_text(sql_body, encoding="utf-8")
    (repo / "metric.md").write_text("# 新增用户指标\n使用 `dwm.target`，定义与口径。", encoding="utf-8")

    result = DatawareSnapshotBuilder(source, output).build()

    assert result.edge_count == 1
    manifest = json.loads((output / "manifest.json").read_text(encoding="utf-8"))
    edges = json.loads((output / "lineage_edges.json").read_text(encoding="utf-8"))
    assert manifest["contains_source_bodies"] is False
    assert edges[0]["source_table"] == "dwd.source"
    assert edges[0]["target_table"] == "dwm.target"
    assert sql_body not in (output / "sql_assets.json").read_text(encoding="utf-8")
