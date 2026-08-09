from backend.agent.intent_router import resolve_intent_from_rules
from backend.analysis.analysis_service import AnalysisService


def test_analysis_question_routes_without_llm():
    assert resolve_intent_from_rules("为什么昨天新增用户收入下降") == "analysis"


def test_analysis_plan_is_deterministic_and_evidence_aware():
    plan, context = AnalysisService().create_plan("为什么昨天新增用户收入下降")
    assert plan.metric_key == "new_user_revenue_fix"
    assert [step.dimension for step in plan.steps if step.dimension] == [
        "dt", "country_code", "platform", "channel"
    ]
    assert context.metrics


def test_contribution_analysis_separates_fact_from_causality():
    report = AnalysisService().analyze_contributions(
        {"US": 80, "JP": 20}, {"US": 100, "JP": 10}
    )
    assert report.facts
    assert report.findings
    assert any("不等于因果" in item for item in report.limitations)
