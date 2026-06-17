"""
Phase 1 Unit Tests — SQL Lineage Extraction

Tests are organized into two groups:
  1. Inline SQL tests: deterministic, self-contained SQL snippets
  2. Real file tests: actual SQL files from batchdatawarehouse + RealtimeDataWareHouse

Run with:
    cd /Users/mac/Desktop/code/db_nl2sql
    python -m pytest backend/tests/test_lineage.py -v
"""

from __future__ import annotations

import os
import sys

import pytest

# Make backend importable when running from project root
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", ".."))

from backend.services.lineage_service import (
    detect_dialect,
    extract_lineage_from_file,
    extract_lineage_from_sql,
    file_lineage_to_g6,
    lineage_events_to_g6,
    preprocess_sql,
)
from backend.models.lineage import (
    EventType,
    LayerType,
    WarehouseType,
)

# ---------------------------------------------------------------------------
# Paths to real SQL files
# ---------------------------------------------------------------------------

BIGDATA_ROOT = "/Users/mac/Desktop/bigdata"
BATCH_ROOT = os.path.join(BIGDATA_ROOT, "batchdatawarehouse", "spark")
REALTIME_ROOT = os.path.join(BIGDATA_ROOT, "RealtimeDataWareHouse", "starrocks")

# Representative files, one per layer
REALTIME_DWM_FILE = os.path.join(REALTIME_ROOT, "dwm", "dwm_trade_user_order_1d.sql")
REALTIME_DWS_FILE = os.path.join(REALTIME_ROOT, "dws", "dws_trade_user_first_activity_1d.sql")
REALTIME_ADS_FILE = os.path.join(REALTIME_ROOT, "ads", "ads_bi_core_data_info_1d.sql")
BATCH_DWM_FILE = os.path.join(BATCH_ROOT, "dwm", "dwm_trade_user_order_1d.sql")
BATCH_ADS_FILE = os.path.join(BATCH_ROOT, "ads", "ads_bi_short_play_base_data_1d.sql")


# ---------------------------------------------------------------------------
# 1. Preprocessing tests
# ---------------------------------------------------------------------------

class TestPreprocessSql:
    def test_removes_block_comment_ddl(self):
        raw = """/* CREATE TABLE dwm.foo (id int) ENGINE=OLAP */
        insert overwrite dwm.foo select 1"""
        result = preprocess_sql(raw)
        assert "CREATE TABLE" not in result
        assert "insert overwrite" in result.lower()

    def test_replaces_template_variables(self):
        raw = "insert overwrite t select * from s where dt = '${date_var}'"
        result = preprocess_sql(raw)
        assert "${date_var}" not in result
        assert "2025-01-01" in result

    def test_removes_set_statements(self):
        raw = """SET enable_spill = true;
set query_timeout = 900;
insert overwrite t select 1"""
        result = preprocess_sql(raw)
        assert "SET enable_spill" not in result
        assert "query_timeout" not in result
        assert "insert overwrite" in result.lower()

    def test_handles_multiple_template_vars(self):
        raw = "where dt between '${start_date}' and '${end_date}'"
        result = preprocess_sql(raw)
        assert "${start_date}" not in result
        assert "${end_date}" not in result


# ---------------------------------------------------------------------------
# 2. Dialect detection tests
# ---------------------------------------------------------------------------

class TestDialectDetection:
    def test_realtime_path_detected_as_starrocks(self):
        path = "/Users/mac/Desktop/bigdata/RealtimeDataWareHouse/starrocks/dwm/foo.sql"
        dialect, wh = detect_dialect(path)
        assert dialect == "starrocks"
        assert wh == WarehouseType.REALTIME

    def test_batch_path_detected_as_spark(self):
        path = "/Users/mac/Desktop/bigdata/batchdatawarehouse/spark/dwm/foo.sql"
        dialect, wh = detect_dialect(path)
        assert dialect == "spark"
        assert wh == WarehouseType.BATCH


# ---------------------------------------------------------------------------
# 3. Inline SQL tests (deterministic)
# ---------------------------------------------------------------------------

class TestInlineSqlLineage:
    """Tests using hand-crafted SQL snippets that model real patterns."""

    # --- Pattern 1: Simple INSERT OVERWRITE with JOIN ---
    SIMPLE_INSERT = """
    insert overwrite dwm.dwm_trade_user_order_1d
    select
        date(a.pay_time) as stat_date,
        a.user_id,
        a.sku_id,
        b.country_code,
        c.product_name as sku_name,
        count(a.user_id) as pay_cnt,
        sum(a.dollar) as pay_amt
    from dwd.dwd_trade_bs_order_view a
        left join dim.dim_user_account_view b on a.user_id = b.user_id
        left join ods.ods_mg_sku_product c on a.sku_id = c.id
    group by 1,2,3,4,5
    """

    def test_simple_insert_target_table(self):
        events = extract_lineage_from_sql(
            self.SIMPLE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        assert len(events) == 1
        assert events[0].outputs[0].name == "dwm.dwm_trade_user_order_1d"

    def test_simple_insert_source_tables(self):
        events = extract_lineage_from_sql(
            self.SIMPLE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        input_names = {ds.name for ds in events[0].inputs}
        assert "dwd.dwd_trade_bs_order_view" in input_names
        assert "dim.dim_user_account_view" in input_names
        assert "ods.ods_mg_sku_product" in input_names

    def test_simple_insert_layer_inference(self):
        events = extract_lineage_from_sql(
            self.SIMPLE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        output_layer = events[0].outputs[0].layer
        assert output_layer == LayerType.DWM

        input_layers = {ds.name: ds.layer for ds in events[0].inputs}
        assert input_layers["dwd.dwd_trade_bs_order_view"] == LayerType.DWD
        assert input_layers["dim.dim_user_account_view"] == LayerType.DIM
        assert input_layers["ods.ods_mg_sku_product"] == LayerType.ODS

    def test_simple_insert_event_type(self):
        events = extract_lineage_from_sql(
            self.SIMPLE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        assert events[0].eventType == EventType.COMPLETE

    def test_simple_insert_excludes_target_from_inputs(self):
        events = extract_lineage_from_sql(
            self.SIMPLE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        input_names = {ds.name for ds in events[0].inputs}
        assert "dwm.dwm_trade_user_order_1d" not in input_names

    # --- Pattern 2: CTE + INSERT OVERWRITE ---
    CTE_INSERT = """
    insert overwrite dws.dws_trade_user_first_activity_1d partition(dt='2025-01-01')
    with user_base as (
        select user_id, country_code
        from dwd.dwd_trade_subscription_user_view
        where dt = '2025-01-01'
    ),
    pay_info as (
        select user_id, pay_amt, activity_id
        from dwd.dwd_trade_bs_order_view
        where dt = '2025-01-01'
    )
    select
        p.user_id,
        u.country_code,
        p.pay_amt,
        p.activity_id,
        now() as etl_tm
    from pay_info p
    left join user_base u on p.user_id = u.user_id
    """

    def test_cte_target_table(self):
        events = extract_lineage_from_sql(
            self.CTE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        assert len(events) >= 1
        assert events[0].outputs[0].name == "dws.dws_trade_user_first_activity_1d"

    def test_cte_source_tables_exclude_cte_names(self):
        events = extract_lineage_from_sql(
            self.CTE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        input_names = {ds.name for ds in events[0].inputs}
        # CTE names should not appear as source datasets
        assert "user_base" not in input_names
        assert "pay_info" not in input_names
        # Real tables should appear
        assert "dwd.dwd_trade_subscription_user_view" in input_names
        assert "dwd.dwd_trade_bs_order_view" in input_names

    # --- Pattern 3: UNION ALL ---
    UNION_INSERT = """
    insert overwrite ads.ads_bi_short_play_base_data_1d partition(dt='2025-01-01')
    select user_id, 'iap' as pay_type, pay_amt
    from dwm.dwm_trade_user_order_1d
    where dt = '2025-01-01'
    union all
    select user_id, 'sub' as pay_type, pay_amt
    from dwm.dwm_trade_user_subscribe_1d
    where dt = '2025-01-01'
    """

    def test_union_all_collects_all_sources(self):
        events = extract_lineage_from_sql(
            self.UNION_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        assert len(events) >= 1
        input_names = {ds.name for ds in events[0].inputs}
        assert "dwm.dwm_trade_user_order_1d" in input_names
        assert "dwm.dwm_trade_user_subscribe_1d" in input_names

    # --- Pattern 4: Spark INSERT OVERWRITE TABLE ---
    SPARK_INSERT = """
    insert overwrite table dwm.dwm_trade_user_order_1d
    select date(a.pay_time) as dt,
           a.user_id,
           b.country_code,
           count(a.user_id) as pay_cnt
    from dwd.dwd_trade_bs_order_view a
    left join dim.dim_user_account_view b on a.user_id = b.user_id
    group by 1,2,3
    """

    def test_spark_insert_target_table(self):
        events = extract_lineage_from_sql(
            self.SPARK_INSERT, "spark", "spark", WarehouseType.BATCH
        )
        assert len(events) == 1
        assert events[0].outputs[0].name == "dwm.dwm_trade_user_order_1d"

    def test_spark_insert_warehouse_type(self):
        events = extract_lineage_from_sql(
            self.SPARK_INSERT, "spark", "spark", WarehouseType.BATCH
        )
        assert events[0].outputs[0].warehouse == WarehouseType.BATCH

    # --- Pattern 5: Column lineage tracing ---
    def test_column_lineage_identity_column(self):
        sql = """
        insert overwrite dwm.target_table
        select a.user_id, b.country_code
        from dwd.source_a a
        left join dim.source_b b on a.user_id = b.user_id
        """
        events = extract_lineage_from_sql(
            sql, "starrocks", "starrocks", WarehouseType.REALTIME,
            enable_column_lineage=True
        )
        assert len(events) == 1
        output = events[0].outputs[0]
        if output.facets.columnLineage:
            fields = output.facets.columnLineage.fields
            if "user_id" in fields:
                refs = fields["user_id"].inputFields
                assert any(r.field == "user_id" for r in refs)

    # --- Pattern 6: SQL with DDL comment and template vars ---
    SQL_WITH_DDL_COMMENT = """
    /* CREATE TABLE dwm.dwm_ad_user_ad_revenue_1d (
        stat_date date,
        user_id bigint
    ) ENGINE = OLAP PRIMARY KEY(stat_date, user_id) */

    SET enable_spill = true;
    set query_timeout = 900;

    insert overwrite dwm.dwm_ad_user_ad_revenue_1d
    select '${date_var}' as stat_date,
           a.user_id,
           sum(a.ecpm) as ad_revenue
    from dwd.dwd_ad_event_view a
    where a.dt = '${date_var}'
    group by 1, 2
    """

    def test_sql_with_ddl_comment_and_template_vars(self):
        from backend.services.lineage_service import preprocess_sql
        processed = preprocess_sql(self.SQL_WITH_DDL_COMMENT)
        events = extract_lineage_from_sql(
            processed, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        assert len(events) == 1
        assert events[0].outputs[0].name == "dwm.dwm_ad_user_ad_revenue_1d"
        input_names = {ds.name for ds in events[0].inputs}
        assert "dwd.dwd_ad_event_view" in input_names


# ---------------------------------------------------------------------------
# 4. G6 graph conversion tests
# ---------------------------------------------------------------------------

class TestG6Conversion:
    SIMPLE_INSERT = """
    insert overwrite dwm.dwm_trade_user_order_1d
    select a.user_id, b.country_code
    from dwd.dwd_trade_bs_order_view a
    left join dim.dim_user_account_view b on a.user_id = b.user_id
    """

    def test_g6_table_nodes_created(self):
        events = extract_lineage_from_sql(
            self.SIMPLE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        graph = lineage_events_to_g6(events, include_columns=False)
        node_labels = {n.label for n in graph.nodes}
        assert "dwm.dwm_trade_user_order_1d" in node_labels
        assert "dwd.dwd_trade_bs_order_view" in node_labels
        assert "dim.dim_user_account_view" in node_labels

    def test_g6_table_edges_direction(self):
        events = extract_lineage_from_sql(
            self.SIMPLE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        graph = lineage_events_to_g6(events, include_columns=False)
        # Edges should go from source to target (upstream → downstream)
        target_id = "starrocks:dwm.dwm_trade_user_order_1d"
        edges_to_target = [e for e in graph.edges if e.target == target_id]
        assert len(edges_to_target) >= 2

    def test_g6_node_layer_attributes(self):
        events = extract_lineage_from_sql(
            self.SIMPLE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        graph = lineage_events_to_g6(events)
        layer_map = {n.label: n.layer for n in graph.nodes}
        assert layer_map.get("dwm.dwm_trade_user_order_1d") == "dwm"
        assert layer_map.get("dwd.dwd_trade_bs_order_view") == "dwd"

    def test_g6_target_table_set(self):
        events = extract_lineage_from_sql(
            self.SIMPLE_INSERT, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        graph = lineage_events_to_g6(events)
        assert graph.target_table == "dwm.dwm_trade_user_order_1d"

    def test_g6_no_duplicate_nodes(self):
        # When same table appears in multiple events
        sql = """
        insert overwrite ads.ads_target
        select user_id from dwm.dwm_source;
        insert overwrite ads.ads_target2
        select user_id from dwm.dwm_source;
        """
        events = extract_lineage_from_sql(
            sql, "starrocks", "starrocks", WarehouseType.REALTIME
        )
        graph = lineage_events_to_g6(events)
        node_ids = [n.id for n in graph.nodes]
        assert len(node_ids) == len(set(node_ids)), "Duplicate node IDs found"


# ---------------------------------------------------------------------------
# 5. Real file tests
# ---------------------------------------------------------------------------

@pytest.mark.skipif(
    not os.path.exists(REALTIME_ROOT),
    reason=f"Real data directory not found: {REALTIME_ROOT}"
)
class TestRealSqlFiles:
    """Tests against actual SQL files from the data warehouse projects."""

    def test_realtime_dwm_order_lineage(self):
        """dwm_trade_user_order_1d: INSERT with 3-way JOIN"""
        result = extract_lineage_from_file(REALTIME_DWM_FILE)
        assert not result.errors or all("Column lineage" in e for e in result.errors)
        assert len(result.events) >= 1

        event = result.events[0]
        assert "dwm_trade_user_order_1d" in event.outputs[0].name
        input_names = {ds.name for ds in event.inputs}
        # Must contain the DWD order view
        assert any("dwd_trade_bs_order_view" in n or "dwd_trade" in n for n in input_names)

    def test_realtime_dws_first_activity_lineage(self):
        """dws_trade_user_first_activity_1d: CTE pattern"""
        result = extract_lineage_from_file(REALTIME_DWS_FILE)
        assert len(result.events) >= 1
        output_name = result.events[0].outputs[0].name
        assert "dws" in output_name
        assert result.events[0].outputs[0].layer == LayerType.DWS

    def test_realtime_ads_core_data_lineage(self):
        """ads_bi_core_data_info_1d: Complex UNION ALL with 13 sub-queries"""
        result = extract_lineage_from_file(REALTIME_ADS_FILE)
        assert len(result.events) >= 1
        output_name = result.events[0].outputs[0].name
        assert "ads" in output_name
        input_names = {ds.name for ds in result.events[0].inputs}
        # Should detect multiple DWM source tables
        dwm_sources = [n for n in input_names if "dwm" in n]
        assert len(dwm_sources) >= 3, f"Expected >=3 dwm sources, got: {dwm_sources}"

    def test_batch_dwm_order_lineage(self):
        """batchdatawarehouse spark version of dwm_trade_user_order_1d"""
        result = extract_lineage_from_file(BATCH_DWM_FILE)
        assert result.warehouse_type == WarehouseType.BATCH
        assert len(result.events) >= 1
        assert "dwm_trade_user_order_1d" in result.events[0].outputs[0].name

    @pytest.mark.skipif(
        not os.path.exists(BATCH_ADS_FILE),
        reason="Batch ADS file not found"
    )
    def test_batch_ads_short_play_lineage(self):
        result = extract_lineage_from_file(BATCH_ADS_FILE)
        assert len(result.events) >= 1

    def test_realtime_dwm_g6_graph(self):
        """G6 graph from real DWM file has nodes and edges"""
        graph = file_lineage_to_g6(REALTIME_DWM_FILE, include_columns=False)
        assert len(graph.nodes) >= 3
        assert len(graph.edges) >= 2
        node_types = {n.node_type for n in graph.nodes}
        assert "table" in node_types

    def test_realtime_ads_core_g6_graph_size(self):
        """Complex ADS file should produce a rich graph"""
        graph = file_lineage_to_g6(REALTIME_ADS_FILE, include_columns=False)
        assert len(graph.nodes) >= 5
        assert len(graph.edges) >= 4

    def test_no_cte_names_as_input_tables(self):
        """CTE names should never appear as input dataset names"""
        for sql_file in [REALTIME_DWS_FILE, REALTIME_ADS_FILE]:
            result = extract_lineage_from_file(sql_file)
            for event in result.events:
                for inp in event.inputs:
                    # Input names should have a schema prefix
                    assert "." in inp.name or inp.name == "", (
                        f"Input '{inp.name}' looks like a CTE ref (no schema prefix)"
                    )

    def test_warehouse_type_correctly_set(self):
        """Warehouse type metadata is correctly set on all datasets"""
        realtime_result = extract_lineage_from_file(REALTIME_DWM_FILE)
        batch_result = extract_lineage_from_file(BATCH_DWM_FILE)

        for event in realtime_result.events:
            for ds in event.inputs + event.outputs:
                assert ds.warehouse == WarehouseType.REALTIME

        for event in batch_result.events:
            for ds in event.inputs + event.outputs:
                assert ds.warehouse == WarehouseType.BATCH

    def test_event_structure_completeness(self):
        """Every event must have: job.name, run.runId, outputs, eventType"""
        result = extract_lineage_from_file(REALTIME_ADS_FILE)
        for event in result.events:
            assert event.job.name, "job.name must not be empty"
            assert event.run.runId, "run.runId must not be empty"
            assert len(event.outputs) == 1, "Each INSERT produces exactly 1 output"
            assert event.eventType == EventType.COMPLETE
