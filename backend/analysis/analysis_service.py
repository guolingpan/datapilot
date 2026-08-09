from __future__ import annotations

from backend.context import DataContextService

from .contribution_analyzer import ContributionAnalyzer
from .planner import AnalysisPlanner
from .query_builder import AnalysisQueryBuilder
from .schemas import AnalysisPlan, AnalysisReport


class AnalysisService:
    def __init__(self, context_service: DataContextService | None = None) -> None:
        self.context_service = context_service or DataContextService()
        self.planner = AnalysisPlanner()
        self.contribution = ContributionAnalyzer()
        self.query_builder = AnalysisQueryBuilder()

    def create_plan(self, question: str) -> tuple[AnalysisPlan, object]:
        context = self.context_service.get_context(question, purpose="analysis")
        return self.planner.plan(question, context), context

    def analyze_contributions(self, current: dict[str, float], baseline: dict[str, float]) -> AnalysisReport:
        rows = self.contribution.calculate(current, baseline)
        facts = [f"{row['dimension_value']} 变化 {row['change']:.2f}" for row in rows[:5]]
        findings = [f"变化绝对值最大的维度是 {rows[0]['dimension_value']}" ] if rows else []
        return AnalysisReport(
            facts=facts, findings=findings,
            limitations=["贡献度表示变化分解，不等于因果关系"],
            evidence=rows,
        )

    def build_queries(self, question: str) -> tuple[AnalysisPlan, object, list[tuple[str, str]]]:
        plan, context = self.create_plan(question)
        if not context.metrics:
            return plan, context, []
        metric = context.metrics[0]
        queries = [("total", self.query_builder.build_comparison(metric))]
        for dimension in ("country_code", "platform", "channel"):
            if dimension in metric.dimensions:
                queries.append((dimension, self.query_builder.build_comparison(metric, dimension)))
        return plan, context, queries
