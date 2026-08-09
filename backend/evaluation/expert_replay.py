from __future__ import annotations

from backend.context.schemas import DataContext, EvidenceRef, ImpactAnalysis, LineageContext, MetricContext
from backend.expert.agent import DeterministicPlanner, ExpertDataAgent
from backend.expert.policies import ExpertGuardrails
from backend.expert.schemas import ExpertResult
from backend.expert.tools import GovernedExpertTools

from .expert_evaluator import ExpertEvaluationCase


class _ReplayContext:
    def __init__(self, metric: MetricContext | None) -> None:
        self.metric = metric

    def get_context(self, question: str, purpose: str = "", user_id: str | None = None) -> DataContext:
        return DataContext(
            question=question, purpose=purpose,
            metrics=[self.metric] if self.metric else [],
        )

    def impact_analysis(self, subject: str) -> ImpactAnalysis:
        edge = LineageContext(
            source_table="dws.revenue_day", target_table=subject,
            evidence=EvidenceRef(source="expert_replay", evidence_level="verified"),
        )
        return ImpactAnalysis(subject=subject, upstream=[edge])


class _ReplayCandidate:
    workflow_status = "SUCCESS"
    error = None

    def __init__(self, columns: list[str], rows: list[list]) -> None:
        self.execution_result = {"columns": columns, "rows": rows, "truncated": False}


class _ReplayTrustedNL2SQL:
    def __init__(self, scenario: str) -> None:
        self.scenario = scenario

    async def run_governed_sql(self, question: str, sql: str, max_rows: int = 200) -> _ReplayCandidate:
        columns = ["dimension_value", "current_value", "baseline_value"]
        positive = self.scenario == "positive_change"
        stable_country = self.scenario == "stable_country_replan"
        if "GROUP BY `country_code`" in sql:
            rows = [["US", 80, 80], ["JP", 20, 20]] if stable_country else (
                [["US", 90, 80], ["JP", 30, 25]] if positive else [["US", 50, 80], ["JP", 30, 20]]
            )
        elif "GROUP BY `platform`" in sql:
            rows = [["android", 75, 65], ["ios", 45, 40]] if positive else [["android", 30, 65], ["ios", 20, 15]]
        elif "GROUP BY `channel`" in sql:
            rows = [["Channel X", 60, 50], ["Channel Y", 60, 55]] if positive else [["Channel X", 10, 50], ["Channel Y", 20, 15]]
        else:
            rows = [["__total__", 120, 105]] if positive else [["__total__", 80, 100]]
        return _ReplayCandidate(columns, rows)


class ReplayExpertRunner:
    """Reproducible evaluation adapter; never claims to be an online DB eval."""

    async def run(self, case: ExpertEvaluationCase) -> ExpertResult:
        metric = None if case.scenario == "metric_not_found" else self._metric(
            include_channel=case.scenario != "missing_channel"
        )
        max_steps = 4 if case.scenario == "budget_guard" else 12
        guardrails = ExpertGuardrails(max_steps=max_steps, max_tool_calls=10, timeout_seconds=10)
        tools = GovernedExpertTools(
            context_service=_ReplayContext(metric),
            nl2sql_service=_ReplayTrustedNL2SQL(case.scenario),
            guardrails=guardrails,
        )
        return await ExpertDataAgent(
            tools, planner=DeterministicPlanner(), guardrails=guardrails,
        ).investigate(case.question)

    @staticmethod
    def _metric(include_channel: bool) -> MetricContext:
        dimensions = ["dt", "country_code", "platform"]
        if include_channel:
            dimensions.append("channel")
        return MetricContext(
            metric_key="revenue", display_name="收入", definition="受治理收入",
            formula="SUM(revenue)", source_table="ads.revenue_day",
            measure_columns=["revenue"], dimensions=dimensions, time_grain="day",
            timezone="Asia/Shanghai", freshness="T+1 09:00", date_column="dt",
            owner="admin", evidence_level="trusted", lifecycle_status="published",
        )
