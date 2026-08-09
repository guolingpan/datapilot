from backend.analysis.analysis_service import AnalysisService
from backend.analysis.query_builder import AnalysisQueryBuilder
from backend.context.schemas import DataContext, MetricContext
from backend.services.sql_safety import is_readonly_sql


def test_analysis_builds_governed_starrocks_queries():
    plan, context, queries = AnalysisService().build_queries("为什么昨天新增用户收入下降")
    assert plan.metric_key == "new_user_revenue_fix"
    assert [label for label, _ in queries] == ["total", "country_code", "platform"]
    for _, sql in queries:
        assert is_readonly_sql(sql)
        assert "ads_bs_day_report_v3" in sql
        assert "new_user_income_fix" in sql
        assert "WHERE `dt` BETWEEN" in sql


def test_analysis_never_builds_unsupported_channel_query():
    _, _, queries = AnalysisService().build_queries("为什么昨天新增用户收入下降")
    assert "channel" not in [label for label, _ in queries]


def test_bitmap_metric_uses_governed_bitmap_formula():
    plan, context, queries = AnalysisService().build_queries("最近7天 DAU 为什么下降")
    assert plan.metric_key == "dau_bitmap"
    assert queries
    for _, sql in queries:
        assert "BITMAP_COUNT(BITMAP_UNION(CASE WHEN" in sql
        assert "SUM(CASE WHEN" not in sql


class UnsupportedFormulaContextService:
    def get_context(self, question, purpose="analysis"):
        return DataContext(
            question=question,
            purpose=purpose,
            metrics=[MetricContext(
                metric_key="ratio_metric",
                display_name="转化率",
                definition="测试复合指标",
                formula="SUM(success_count) / SUM(total_count)",
                source_table="ads.ads_bs_day_report_v3",
                measure_columns=["success_count", "total_count"],
                dimensions=["dt", "country_code"],
                time_grain="day",
                evidence_level="verified",
                lifecycle_status="published",
            )],
        )


def test_unsupported_governed_formula_is_rejected_instead_of_guessed():
    service = AnalysisService(context_service=UnsupportedFormulaContextService())
    plan, _context, queries = service.build_queries("为什么转化率下降")
    assert queries == []
    assert not any(step.executable for step in plan.steps)
    assert any("不支持指标公式" in warning for warning in plan.warnings)


def test_query_builder_uses_metric_timezone_freshness_and_date_column():
    metric = MetricContext(
        metric_key="custom_time_metric",
        display_name="自定义时间指标",
        definition="测试最小时间语义",
        formula="SUM(amount)",
        source_table="ads.custom_metric_1d",
        measure_columns=["amount"],
        dimensions=["event_date", "country_code"],
        time_grain="day",
        timezone="America/Los_Angeles",
        default_comparison="day_over_day",
        freshness="T+2 06:30",
        date_column="event_date",
        evidence_level="verified",
        lifecycle_status="published",
    )
    sql = AnalysisQueryBuilder().build_comparison(metric, "country_code")
    assert "`event_date` BETWEEN" in sql
    assert "America/Los_Angeles" in sql
    assert "'06:30:00'" in sql
    assert "INTERVAL 2 DAY" in sql
    assert "INTERVAL 3 DAY" in sql
    assert "CURRENT_DATE" not in sql
