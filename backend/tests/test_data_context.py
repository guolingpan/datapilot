from backend.context import DataContextService
from backend.context.schemas import MetricContext


def test_context_resolves_metric_table_and_business_rules():
    context = DataContextService().get_context(
        "查询最近7天美国 Android 新增用户收入", purpose="nl2sql"
    )
    assert context.metrics[0].metric_key == "new_user_revenue_fix"
    assert any(table.table_name == "ads.ads_bs_day_report_v3" for table in context.tables)
    assert any("修正版" in rule for rule in context.business_rules)


def test_context_resolves_dwm_layer_catalog():
    context = DataContextService().get_context("dwm 层有哪些表，各自的主题域是什么")
    assert context.tables
    assert all(table.warehouse_layer == "dwm" for table in context.tables)
    assert all(table.business_domain for table in context.tables)


def test_impact_analysis_returns_offline_lineage_or_warning():
    result = DataContextService().impact_analysis("ads.ads_bs_day_report_v3")
    assert result.subject == "ads.ads_bs_day_report_v3"
    assert result.upstream or result.downstream or result.impacted_metrics or result.warnings


def test_legacy_metric_context_receives_backward_compatible_time_defaults():
    metric = MetricContext(
        metric_key="legacy_metric",
        display_name="旧指标",
        definition="未声明时间语义的历史指标",
        formula="SUM(amount)",
        source_table="ads.legacy_metric_1d",
        measure_columns=["amount"],
        dimensions=["dt"],
        time_grain="day",
        evidence_level="verified",
        lifecycle_status="published",
    )
    assert metric.timezone == "Asia/Shanghai"
    assert metric.default_comparison == "day_over_day"
    assert metric.freshness == "T+1 09:00"
    assert metric.date_column == "dt"
