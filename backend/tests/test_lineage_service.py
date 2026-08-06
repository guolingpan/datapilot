"""
lineage_service 补充测试 — 覆盖 test_lineage.py 未覆盖的模块：

  1. preprocess_sql 的 date_sub/date_add 简写归一化
  2. extract_select_lineage（NL2SQL 查询血缘）
  3. 列级血缘深测：IDENTITY / AGGREGATION / DDL schema 消歧 / CTE 穿透
  4. patches_to_lineage_events（手动补丁，inactive 过滤）
  5. 环路保护（_has_cycle / _remove_back_edges）
  6. 目录批量扫描 + TTL 缓存 + 缓存失效

运行：
    cd /Users/mac/Desktop/code/datapilot
    .venv/bin/python -m pytest backend/tests/test_lineage_service.py -q
"""
from __future__ import annotations

import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", ".."))

from backend.models.lineage import (
    LayerType,
    ManualLineagePatch,
    WarehouseType,
)
from backend.services.lineage_service import (
    extract_lineage_from_directory,
    extract_lineage_from_directory_cached,
    extract_lineage_from_sql,
    extract_select_lineage,
    invalidate_lineage_cache,
    lineage_events_to_g6,
    patches_to_lineage_events,
    preprocess_sql,
)

SR = "starrocks"


# ---------------------------------------------------------------------------
# 1. preprocess: date_sub/date_add shorthand
# ---------------------------------------------------------------------------

class TestPreprocessDateShorthand:
    def test_date_sub_positive_becomes_interval(self):
        out = preprocess_sql("select date_sub(dt, 7) from t")
        assert "interval 7 day" in out.lower()

    def test_date_sub_negative_flips_to_date_add(self):
        out = preprocess_sql("select date_sub(dt, -1) from t")
        low = out.lower()
        assert "date_add" in low
        assert "interval 1 day" in low

    def test_date_add_negative_flips_to_date_sub(self):
        out = preprocess_sql("select date_add(dt, -3) from t")
        low = out.lower()
        assert "date_sub" in low
        assert "interval 3 day" in low


# ---------------------------------------------------------------------------
# 2. extract_select_lineage（NL2SQL 专用）
# ---------------------------------------------------------------------------

class TestSelectLineage:
    def test_join_query_inputs_and_virtual_output(self):
        sql = """
        SELECT a.user_id, b.country_code
        FROM dwd.order_detail a
        LEFT JOIN dim.user_info b ON a.user_id = b.user_id
        """
        event = extract_select_lineage(sql, SR, WarehouseType.REALTIME)
        assert event is not None
        input_names = {ds.name for ds in event.inputs}
        assert input_names == {"dwd.order_detail", "dim.user_info"}
        assert event.outputs[0].name == "query_result"

    def test_cte_names_excluded(self):
        sql = """
        WITH base AS (SELECT user_id, amount FROM dwd.pay_log WHERE dt = '2025-01-01')
        SELECT user_id, SUM(amount) AS total FROM base GROUP BY user_id
        """
        event = extract_select_lineage(sql, SR, WarehouseType.REALTIME)
        assert event is not None
        input_names = {ds.name for ds in event.inputs}
        assert "base" not in input_names
        assert "dwd.pay_log" in input_names

    def test_no_tables_returns_none(self):
        assert extract_select_lineage("SELECT 1", SR, WarehouseType.REALTIME) is None

    def test_insert_statement_returns_none(self):
        sql = "INSERT INTO dwm.t SELECT user_id FROM dwd.s"
        assert extract_select_lineage(sql, SR, WarehouseType.REALTIME) is None

    def test_layer_inferred_on_inputs(self):
        sql = "SELECT * FROM ods.raw_log"
        event = extract_select_lineage(sql, SR, WarehouseType.REALTIME)
        assert event is not None
        assert event.inputs[0].layer == LayerType.ODS


# ---------------------------------------------------------------------------
# 3. 列级血缘深测
# ---------------------------------------------------------------------------

class TestColumnLineageDeep:
    def test_identity_column_transformation(self):
        sql = """
        INSERT OVERWRITE dwm.t
        SELECT a.user_id FROM dwd.source_a a
        """
        events = extract_lineage_from_sql(
            sql, SR, SR, WarehouseType.REALTIME, enable_column_lineage=True
        )
        fields = events[0].outputs[0].facets.columnLineage.fields
        assert "user_id" in fields
        assert fields["user_id"].transformationType == "IDENTITY"
        refs = fields["user_id"].inputFields
        assert any(r.name == "dwd.source_a" and r.field == "user_id" for r in refs)

    def test_aggregation_transformation(self):
        sql = """
        INSERT OVERWRITE dwm.t
        SELECT a.user_id, SUM(a.dollar) AS pay_amt
        FROM dwd.source_a a
        GROUP BY a.user_id
        """
        events = extract_lineage_from_sql(
            sql, SR, SR, WarehouseType.REALTIME, enable_column_lineage=True
        )
        fields = events[0].outputs[0].facets.columnLineage.fields
        assert fields["pay_amt"].transformationType == "AGGREGATION"
        refs = fields["pay_amt"].inputFields
        assert any(r.name == "dwd.source_a" and r.field == "dollar" for r in refs)

    def test_ddl_schema_keeps_qualified_attribution(self):
        """注入 DDL schema 后，带表前缀的列仍应正确归属真实表（回归保护）。"""
        sql = """
        INSERT OVERWRITE dwm.t
        SELECT a.user_id
        FROM dwd.source_a a
        LEFT JOIN dim.source_b b ON a.user_id = b.user_id
        """
        ddl_map = {
            "dwd.source_a": "CREATE TABLE dwd.source_a (user_id BIGINT, dollar DECIMAL(10,2))",
            "dim.source_b": "CREATE TABLE dim.source_b (user_id BIGINT, country_code VARCHAR(10))",
        }
        events = extract_lineage_from_sql(
            sql, SR, SR, WarehouseType.REALTIME,
            enable_column_lineage=True, ddl_map=ddl_map,
        )
        fields = events[0].outputs[0].facets.columnLineage.fields
        assert "user_id" in fields
        refs = fields["user_id"].inputFields
        assert any(r.name == "dwd.source_a" and r.field == "user_id" for r in refs)
        # 不能把 JOIN 右表误判为来源
        assert not any(r.name == "dim.source_b" for r in refs)

    def test_unqualified_ambiguous_column_limitation(self):
        """已知限制（sqlglot 29.0.1 实测）：不带表前缀的歧义列 lineage 止于
        Placeholder，refs 可能为空——服务层不崩溃、表级事件正常产出即通过。"""
        sql = """
        INSERT OVERWRITE dwm.t
        SELECT user_id
        FROM dwd.source_a a
        LEFT JOIN dim.source_b b ON a.user_id = b.user_id
        """
        events = extract_lineage_from_sql(
            sql, SR, SR, WarehouseType.REALTIME, enable_column_lineage=True
        )
        assert len(events) == 1
        input_names = {ds.name for ds in events[0].inputs}
        assert input_names == {"dwd.source_a", "dim.source_b"}

    def test_column_lineage_traces_through_cte(self):
        """带 CTE 别名的限定列引用应穿透 CTE，落到真实表 dwd.pay_log。"""
        sql = """
        INSERT OVERWRITE dwm.t
        WITH base AS (SELECT user_id, amount FROM dwd.pay_log)
        SELECT base.user_id, base.amount FROM base
        """
        events = extract_lineage_from_sql(
            sql, SR, SR, WarehouseType.REALTIME, enable_column_lineage=True
        )
        assert len(events) == 1
        # CTE 名不允许出现在表级 inputs
        input_names = {ds.name for ds in events[0].inputs}
        assert "base" not in input_names
        assert "dwd.pay_log" in input_names
        # 列级血缘必须穿透 CTE 归因到真实表
        facet = events[0].outputs[0].facets.columnLineage
        assert facet and "amount" in facet.fields
        refs = facet.fields["amount"].inputFields
        assert any(r.name == "dwd.pay_log" and r.field == "amount" for r in refs)
        assert all(r.name.split(".")[-1].lower() != "base" for r in refs)


# ---------------------------------------------------------------------------
# 4. 手动血缘补丁
# ---------------------------------------------------------------------------

class TestManualPatches:
    def test_active_patch_converted(self):
        patches = [
            ManualLineagePatch(source_table="ods.user_raw", target_table="dwd.user_clean"),
        ]
        events = patches_to_lineage_events(patches)
        assert len(events) == 1
        assert events[0].inputs[0].name == "ods.user_raw"
        assert events[0].outputs[0].name == "dwd.user_clean"
        assert events[0].job.namespace == "manual"

    def test_inactive_patch_skipped(self):
        patches = [
            ManualLineagePatch(source_table="ods.a", target_table="dwd.b", active=False),
            ManualLineagePatch(source_table="ods.c", target_table="dwd.d", active=True),
        ]
        events = patches_to_lineage_events(patches)
        assert len(events) == 1
        assert events[0].outputs[0].name == "dwd.d"


# ---------------------------------------------------------------------------
# 5. 环路保护
# ---------------------------------------------------------------------------

class TestCycleGuard:
    def test_cycle_between_two_tables_is_broken(self):
        """a→b 与 b→a 同时存在时，G6 转换必须去掉回边，输出无环图。"""
        sql = """
        INSERT OVERWRITE dwm.table_b SELECT user_id FROM dwd.table_a;
        INSERT OVERWRITE dwd.table_a SELECT user_id FROM dwm.table_b;
        """
        events = extract_lineage_from_sql(sql, SR, SR, WarehouseType.REALTIME)
        assert len(events) == 2
        graph = lineage_events_to_g6(events)
        pairs = {(e.source, e.target) for e in graph.edges}
        a = "starrocks:dwd.table_a"
        b = "starrocks:dwm.table_b"
        assert not ((a, b) in pairs and (b, a) in pairs), "回边未被移除，图仍有环"

    def test_dag_graph_keeps_all_edges(self):
        sql = """
        INSERT OVERWRITE dwm.mid SELECT user_id FROM ods.raw;
        INSERT OVERWRITE ads.final SELECT user_id FROM dwm.mid;
        """
        events = extract_lineage_from_sql(sql, SR, SR, WarehouseType.REALTIME)
        graph = lineage_events_to_g6(events)
        # 无环图：2 条边全部保留
        assert len(graph.edges) == 2


# ---------------------------------------------------------------------------
# 6. 目录批量扫描 + 缓存
# ---------------------------------------------------------------------------

@pytest.fixture
def sql_dir(tmp_path):
    d = tmp_path / "starrocks"
    d.mkdir()
    (d / "job_a.sql").write_text(
        "INSERT OVERWRITE dwm.t1 SELECT user_id FROM dwd.s1", encoding="utf-8"
    )
    (d / "job_b.sql").write_text(
        "INSERT OVERWRITE ads.t2 SELECT user_id FROM dwm.t1", encoding="utf-8"
    )
    (d / "note.txt").write_text("not a sql file", encoding="utf-8")
    return str(d)


class TestDirectoryScanAndCache:
    def test_scan_counts_only_sql_files(self, sql_dir):
        batch = extract_lineage_from_directory(sql_dir)
        assert batch.scanned_files == 2
        assert batch.total_events == 2
        assert batch.failed_files == 0

    def test_cached_returns_same_object_within_ttl(self, sql_dir):
        invalidate_lineage_cache(sql_dir)
        first = extract_lineage_from_directory_cached(sql_dir, ttl_sec=300)
        second = extract_lineage_from_directory_cached(sql_dir, ttl_sec=300)
        assert first is second  # 缓存命中返回同一对象
        invalidate_lineage_cache(sql_dir)

    def test_invalidate_forces_rescan(self, sql_dir):
        first = extract_lineage_from_directory_cached(sql_dir, ttl_sec=300)
        invalidate_lineage_cache(sql_dir)
        second = extract_lineage_from_directory_cached(sql_dir, ttl_sec=300)
        assert first is not second
        assert second.total_events == first.total_events
        invalidate_lineage_cache(sql_dir)
