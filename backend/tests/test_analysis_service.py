import pytest

from backend.agent.intent_router import resolve_intent_from_rules
from backend.analysis.analysis_service import AnalysisService
from backend.analysis.schemas import AnalysisPlan, AnalysisResult, AnalysisStep, Insight


def test_analysis_question_routes_without_llm():
    assert resolve_intent_from_rules("为什么昨天新增用户收入下降") == "analysis"


def test_analysis_plan_is_deterministic_and_evidence_aware():
    plan, context = AnalysisService().create_plan("为什么昨天新增用户收入下降")
    assert plan.metric_key == "new_user_revenue_fix"
    assert [step.dimension for step in plan.steps if step.dimension] == [
        "country_code", "platform"
    ]
    assert plan.execution_strategy == "independent_dimension_breakdown"
    assert all(step.sql for step in plan.steps if step.executable)
    assert any("channel" in warning for warning in plan.warnings)
    assert context.metrics


def test_analysis_public_structures_are_explicit_models():
    assert AnalysisPlan.model_fields
    assert AnalysisStep.model_fields
    assert AnalysisResult.model_fields
    assert Insight.model_fields


class FakeAnalysisDatabase:
    async def explain_query(self, sql):
        return True, "", []

    async def execute_query(self, sql, max_rows=200):
        columns = ["dimension_value", "current_value", "baseline_value"]
        if "GROUP BY `country_code`" in sql:
            return columns, [["US", 70, 100], ["JP", 20, 15]]
        if "GROUP BY `platform`" in sql:
            return columns, [["android", 60, 90], ["ios", 30, 25]]
        return columns, [["__total__", 90, 115]]


@pytest.mark.asyncio
async def test_analysis_execution_returns_structured_local_insights():
    result = await AnalysisService().execute(
        "为什么昨天新增用户收入下降", FakeAnalysisDatabase(),
    )
    assert isinstance(result, AnalysisResult)
    assert result.status == "completed"
    assert result.executed_steps == [1, 2, 3]
    assert any(item.kind == "fact" and item.change == -25 for item in result.insights)
    assert any(
        item.kind == "driver" and item.dimension == "country_code" and item.dimension_value == "US"
        for item in result.insights
    )
    assert any("不代表因果" in item for item in result.limitations)
    assert result.metadata == {"sql_source": "governed_metric_context", "external_llm_used": False}
