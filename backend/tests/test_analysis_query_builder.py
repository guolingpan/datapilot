from backend.analysis.analysis_service import AnalysisService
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
