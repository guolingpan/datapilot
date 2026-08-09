from __future__ import annotations

from typing import Any

from backend.analysis.contribution_analyzer import ContributionAnalyzer
from backend.analysis.query_builder import AnalysisQueryBuilder
from backend.context import DataContextService
from backend.context.schemas import MetricContext
from backend.nl2sql import NL2SQLService

from .policies import ExpertGuardrails
from .schemas import ContributionResult, DimensionBreakdown, DrillDownTarget


class GovernedExpertTools:
    """Narrow business tools. There is deliberately no raw SQL execution tool."""

    def __init__(
        self,
        *,
        context_service: DataContextService | None = None,
        nl2sql_service: NL2SQLService,
        guardrails: ExpertGuardrails | None = None,
    ) -> None:
        self.context = context_service or DataContextService()
        self.nl2sql = nl2sql_service
        self.guardrails = guardrails or ExpertGuardrails()
        self.query_builder = AnalysisQueryBuilder()
        self.contribution = ContributionAnalyzer()

    def search_metric(self, question: str) -> list[MetricContext]:
        self.guardrails.authorize("search_metric")
        return self.context.get_context(question, purpose="expert_analysis").metrics

    def search_metadata(self, question: str) -> list[dict[str, Any]]:
        self.guardrails.authorize("search_metadata")
        context = self.context.get_context(question, purpose="expert_analysis")
        return [item.model_dump() for item in context.tables]

    def search_glossary(self, question: str) -> list[dict[str, Any]]:
        self.guardrails.authorize("search_glossary")
        context = self.context.get_context(question, purpose="expert_analysis")
        return [item.model_dump() for item in context.glossary]

    def get_lineage(self, table: str) -> dict[str, Any]:
        self.guardrails.authorize("get_lineage")
        impact = self.context.impact_analysis(table)
        return {
            "upstream": [edge.model_dump() for edge in impact.upstream],
            "downstream": [edge.model_dump() for edge in impact.downstream],
        }

    def get_impact_analysis(self, subject: str) -> dict[str, Any]:
        self.guardrails.authorize("get_impact_analysis")
        return self.context.impact_analysis(subject).model_dump()

    def check_freshness(self, metric: MetricContext) -> dict[str, str]:
        self.guardrails.authorize("check_freshness")
        return {
            "timezone": metric.timezone,
            "freshness": metric.freshness,
            "date_column": metric.date_column,
            "default_comparison": metric.default_comparison,
            "status": "configured",
            "note": "仅确认治理配置；是否已产出最新分区需要运行态数据质量接入",
        }

    async def run_nl2sql(self, question: str, *, session_id: str = "") -> dict[str, Any]:
        self.guardrails.authorize("run_nl2sql")
        candidate = await self.nl2sql.run(
            question,
            session_id=session_id,
            enable_explain=True,
            enable_execution=True,
        )
        return candidate.model_dump()

    async def query_metric(
        self,
        metric: MetricContext,
        *,
        dimension: str | None = None,
        filters: dict[str, str | int | float] | None = None,
    ) -> DimensionBreakdown:
        self.guardrails.authorize("query_metric")
        sql = self.query_builder.build_comparison(metric, dimension, filters)
        candidate = await self.nl2sql.run_governed_sql(
            f"受治理指标 {metric.metric_key} 对比分析",
            sql,
            max_rows=200,
        )
        if candidate.workflow_status != "SUCCESS" or not candidate.execution_result:
            raise RuntimeError(candidate.error or "Trusted NL2SQL 未返回执行结果")
        columns = candidate.execution_result.get("columns", [])
        rows = candidate.execution_result.get("rows", [])
        contributions = self._contributions(dimension or "total", columns, rows)
        target = self._select_declining_target(dimension, filters or {}, contributions)
        return DimensionBreakdown(
            dimension=dimension or "total",
            filters=filters or {},
            rows=contributions,
            selected_target=target,
        )

    async def compare_period(self, metric: MetricContext) -> DimensionBreakdown:
        self.guardrails.authorize("compare_period")
        return await self.query_metric(metric)

    async def drill_down(
        self,
        metric: MetricContext,
        dimension: str,
        filters: dict[str, str | int | float] | None = None,
    ) -> DimensionBreakdown:
        self.guardrails.authorize("drill_down")
        return await self.query_metric(metric, dimension=dimension, filters=filters)

    def _contributions(
        self, dimension: str, columns: list[str], rows: list[list[Any]],
    ) -> list[ContributionResult]:
        indexes = {name: index for index, name in enumerate(columns)}
        required = {"dimension_value", "current_value", "baseline_value"}
        if not required <= indexes.keys():
            raise ValueError("指标工具结果缺少标准字段")
        current = {str(row[indexes["dimension_value"]]): float(row[indexes["current_value"]] or 0) for row in rows}
        baseline = {str(row[indexes["dimension_value"]]): float(row[indexes["baseline_value"]] or 0) for row in rows}
        return [ContributionResult(dimension=dimension, **item) for item in self.contribution.calculate(current, baseline)]

    @staticmethod
    def _select_declining_target(
        dimension: str | None,
        filters: dict[str, str | int | float],
        rows: list[ContributionResult],
    ) -> DrillDownTarget | None:
        if not dimension:
            return None
        declining = [row for row in rows if row.change < 0]
        if not declining:
            return None
        driver = min(declining, key=lambda item: item.change)
        next_filters = dict(filters)
        next_filters[dimension] = driver.dimension_value
        return DrillDownTarget(
            dimension=dimension,
            value=driver.dimension_value,
            filters=next_filters,
            change=driver.change,
            contribution=driver.contribution,
        )
