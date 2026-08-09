from __future__ import annotations

import pytest

from backend.context.schemas import DataContext, EvidenceRef, ImpactAnalysis, LineageContext, MetricContext
from backend.config import Settings
from backend.expert.agent import DeepAgentsPlanner, ExpertDataAgent, PlanningDecision
from backend.expert.policies import ExpertGuardrails
from backend.expert.tools import GovernedExpertTools


METRIC = MetricContext(
    metric_key="revenue", display_name="收入", definition="已确认收入",
    formula="SUM(revenue)", source_table="ads.revenue_day", measure_columns=["revenue"],
    dimensions=["dt", "country_code", "platform", "channel"], time_grain="day",
    timezone="Asia/Shanghai", freshness="T+1 09:00", date_column="dt",
    owner="admin", evidence_level="trusted", lifecycle_status="published",
)


class FakeContext:
    def get_context(self, question, purpose="", user_id=None):
        return DataContext(question=question, purpose=purpose, metrics=[METRIC])

    def impact_analysis(self, subject):
        edge = LineageContext(
            source_table="dws.revenue_day", target_table=subject,
            evidence=EvidenceRef(source="fixture", evidence_level="verified"),
        )
        return ImpactAnalysis(subject=subject, upstream=[edge])


class FakeDatabase:
    def __init__(self, stable_country: bool = False):
        self.sql: list[str] = []
        self.stable_country = stable_country

    async def explain_query(self, sql):
        self.sql.append(sql)
        return True, "", []

    async def execute_query(self, sql, max_rows=200):
        columns = ["dimension_value", "current_value", "baseline_value"]
        if "GROUP BY `country_code`" in sql:
            if self.stable_country:
                return columns, [["US", 80, 80], ["JP", 20, 20]]
            return columns, [["US", 50, 80], ["JP", 30, 20]]
        if "GROUP BY `platform`" in sql:
            return columns, [["android", 30, 65], ["ios", 20, 15]]
        if "GROUP BY `channel`" in sql:
            return columns, [["Channel X", 10, 50], ["Channel Y", 20, 15]]
        return columns, [["__total__", 80, 100]]


class FakeCandidate:
    def __init__(self, execution_result=None):
        self.workflow_status = "SUCCESS"
        self.execution_result = execution_result
        self.error = None

    def model_dump(self):
        return {"workflow_status": self.workflow_status, "sql": "SELECT 1"}


class FakeTrustedService:
    def __init__(self, database):
        self.database = database

    async def run_governed_sql(self, question, sql, max_rows=200):
        ok, error, _warnings = await self.database.explain_query(sql)
        if not ok:
            candidate = FakeCandidate()
            candidate.workflow_status = "EXECUTION_FAILED"
            candidate.error = error
            return candidate
        columns, rows = await self.database.execute_query(sql, max_rows=max_rows)
        return FakeCandidate({"columns": columns, "rows": rows})


class FixedPlanner:
    async def plan(self, question, metric, available_dimensions, evidence):
        return PlanningDecision(
            objective=question, dimensions=["country_code", "platform", "channel"],
        )


def tools(database, guardrails=None):
    return GovernedExpertTools(
        context_service=FakeContext(), nl2sql_service=FakeTrustedService(database),
        guardrails=guardrails,
    )


def test_expert_tool_policy_has_no_raw_sql_escape_hatch():
    governed = tools(FakeDatabase())
    with pytest.raises(PermissionError):
        governed.guardrails.authorize("execute_sql")
    assert not hasattr(governed, "execute_sql")
    assert not hasattr(governed, "run_sql")


def test_expert_planner_is_a_real_deepagents_graph():
    planner = DeepAgentsPlanner(Settings(
        llm_api_key="test-key", llm_model="qwen-plus",
        llm_base_url="https://example.invalid/v1",
    ))
    assert planner._agent.name == "datapilot_expert_planner"
    assert "model" in planner._agent.nodes
    assert {"execute", "task", "write_file", "delete"} <= planner.excluded_tools


@pytest.mark.asyncio
async def test_run_nl2sql_tool_can_only_call_trusted_service():
    class Candidate:
        def model_dump(self):
            return {"workflow_status": "SUCCESS", "sql": "SELECT 1"}

    class TrustedService:
        def __init__(self):
            self.kwargs = None

        async def run(self, question, **kwargs):
            self.kwargs = kwargs
            return Candidate()

    service = TrustedService()
    governed = GovernedExpertTools(context_service=FakeContext(), nl2sql_service=service)
    result = await governed.run_nl2sql("查询收入", session_id="s1")
    assert result["workflow_status"] == "SUCCESS"
    assert service.kwargs["enable_explain"] is True
    assert service.kwargs["enable_execution"] is True
    assert "database" not in service.kwargs


@pytest.mark.asyncio
async def test_dynamic_drill_down_selects_largest_declining_path():
    database = FakeDatabase()
    result = await ExpertDataAgent(tools(database), planner=FixedPlanner()).investigate("为什么昨天收入下降")
    assert result.status == "completed"
    assert [(item.dimension, item.value) for item in result.insight.key_drivers] == [
        ("country_code", "US"), ("platform", "android"), ("channel", "Channel X"),
    ]
    platform_sql = next(sql for sql in database.sql if "GROUP BY `platform`" in sql)
    channel_sql = next(sql for sql in database.sql if "GROUP BY `channel`" in sql)
    assert "`country_code` = 'US'" in platform_sql
    assert "`country_code` = 'US'" in channel_sql
    assert "`platform` = 'android'" in channel_sql


@pytest.mark.asyncio
async def test_evidence_chain_is_grounded_and_calculated_locally():
    result = await ExpertDataAgent(tools(FakeDatabase()), planner=FixedPlanner()).investigate("为什么昨天收入下降")
    assert result.insight.confidence == "high"
    assert {item.kind for item in result.insight.evidence} >= {
        "metric", "freshness", "comparison", "breakdown", "lineage",
    }
    assert "country_code=US" in result.insight.summary
    assert result.tool_calls_used == 7
    assert all(item.tool != "execute_sql" for item in result.tool_trace)


@pytest.mark.asyncio
async def test_expert_emits_public_plan_and_tool_progress_without_sql():
    events = []

    async def progress(payload):
        events.append(payload)

    await ExpertDataAgent(tools(FakeDatabase()), planner=FixedPlanner()).investigate(
        "为什么昨天收入下降", progress_callback=progress,
    )
    assert any(item["phase"] == "plan" for item in events)
    assert any(item["phase"] == "tool" and item["tool"]["tool"] == "drill_down" for item in events)
    serialized = str(events).lower()
    assert "select " not in serialized
    assert "hidden" not in serialized


@pytest.mark.asyncio
async def test_stable_dimension_triggers_bounded_replan_without_filter():
    database = FakeDatabase(stable_country=True)
    result = await ExpertDataAgent(tools(database), planner=FixedPlanner()).investigate("为什么昨天收入下降")
    assert result.replan_count == 1
    platform_sql = next(sql for sql in database.sql if "GROUP BY `platform`" in sql)
    assert "`country_code` =" not in platform_sql
    assert result.plan.revision == 1


@pytest.mark.asyncio
async def test_step_guard_returns_current_evidence_instead_of_looping():
    guard = ExpertGuardrails(max_steps=4, max_tool_calls=10, timeout_seconds=5)
    result = await ExpertDataAgent(
        tools(FakeDatabase(), guard), planner=FixedPlanner(), guardrails=guard,
    ).investigate("为什么昨天收入下降")
    assert result.status == "guard_exhausted"
    assert result.tool_calls_used == 4
    assert result.insight.evidence
    assert any("执行预算" in item for item in result.insight.unresolved_questions)


@pytest.mark.asyncio
async def test_planner_cannot_introduce_ungoverned_dimension():
    class HallucinatingPlanner:
        async def plan(self, question, metric, available_dimensions, evidence):
            return PlanningDecision(objective=question, dimensions=["secret_field", "country_code"])

    result = await ExpertDataAgent(tools(FakeDatabase()), planner=HallucinatingPlanner()).investigate("收入下降")
    assert all(item.dimension != "secret_field" for item in result.breakdowns)
    assert "secret_field" not in " ".join(item.output_summary for item in result.tool_trace)


def test_query_builder_escapes_dynamic_dimension_values():
    from backend.analysis.query_builder import AnalysisQueryBuilder

    sql = AnalysisQueryBuilder().build_comparison(
        METRIC, "platform", {"country_code": "US' OR 1=1 --"},
    )
    assert "`country_code` = 'US'' OR 1=1 --'" in sql
