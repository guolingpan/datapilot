from __future__ import annotations

import asyncio
from typing import Any, Protocol

from backend.context import DataContextService
from backend.context.schemas import DataContext, MetricContext

from .contribution_analyzer import ContributionAnalyzer
from .planner import AnalysisPlanner
from .query_builder import AnalysisQueryBuilder
from .schemas import (
    AnalysisPlan,
    AnalysisResult,
    AnalysisStep,
    ContributionEvidence,
    Insight,
)


class AnalysisDatabase(Protocol):
    async def explain_query(self, sql: str) -> tuple[bool, str, list[str]]: ...
    async def execute_query(self, sql: str, max_rows: int = 200) -> tuple[list[str], list[list[Any]]]: ...


class AnalysisService:
    """Deterministic governed-metric analysis; no LLM participates in SQL generation."""

    def __init__(self, context_service: DataContextService | None = None) -> None:
        self.context_service = context_service or DataContextService()
        self.planner = AnalysisPlanner()
        self.contribution = ContributionAnalyzer()
        self.query_builder = AnalysisQueryBuilder()

    def create_plan(self, question: str) -> tuple[AnalysisPlan, DataContext]:
        context = self.context_service.get_context(question, purpose="analysis")
        plan = self.planner.plan(question, context)
        if not context.metrics or not plan.metric_key:
            return plan, context
        metric = next(item for item in context.metrics if item.metric_key == plan.metric_key)
        return self._attach_governed_sql(plan, metric), context

    def build_queries(self, question: str) -> tuple[AnalysisPlan, DataContext, list[tuple[str, str]]]:
        """Compatibility view of executable plan steps for API and tests."""
        plan, context = self.create_plan(question)
        queries = [
            (step.dimension or "total", step.sql)
            for step in plan.steps if step.executable and step.sql
        ]
        return plan, context, queries

    async def execute(
        self,
        question: str,
        database: AnalysisDatabase,
        *,
        offline: bool = False,
        explain_timeout: float = 15,
        query_timeout: float = 20,
    ) -> AnalysisResult:
        plan, _context = self.create_plan(question)
        if offline:
            return AnalysisResult(
                plan=plan,
                status="not_executed",
                limitations=["StarRocks 当前为离线模式，未执行分析查询"],
            )
        executable_steps = [step for step in plan.steps if step.executable and step.sql]
        if not executable_steps:
            return AnalysisResult(
                plan=plan,
                status="not_executed",
                limitations=["没有可执行的已发布指标查询；请先完成指标治理或公式支持"],
            )

        evidence: list[ContributionEvidence] = []
        insights: list[Insight] = []
        limitations = [warning for warning in plan.warnings]
        executed_steps: list[int] = []
        failed_steps: list[int] = []
        for step in executable_steps:
            try:
                ok, error, explain_warnings = await asyncio.wait_for(
                    database.explain_query(step.sql), timeout=explain_timeout,
                )
                if not ok:
                    failed_steps.append(step.order)
                    limitations.append(f"步骤 {step.order} 未通过 EXPLAIN：{error[:160]}")
                    continue
                if any("笛卡尔积" in warning or "CROSS JOIN" in warning.upper()
                       for warning in explain_warnings):
                    failed_steps.append(step.order)
                    limitations.append(f"步骤 {step.order} 因笛卡尔积风险被阻断")
                    continue
                columns, rows = await asyncio.wait_for(
                    database.execute_query(step.sql, max_rows=200), timeout=query_timeout,
                )
                step_evidence = self._rows_to_evidence(step, columns, rows)
                evidence.extend(step_evidence)
                insights.extend(self._insights_for_step(step, step_evidence))
                executed_steps.append(step.order)
            except asyncio.TimeoutError:
                failed_steps.append(step.order)
                limitations.append(f"步骤 {step.order} 查询超过安全时限")
            except Exception as exc:
                failed_steps.append(step.order)
                limitations.append(f"步骤 {step.order} 查询失败：{str(exc)[:160]}")

        limitations.append("贡献度是变化分解，不代表因果关系")
        status = "completed" if executed_steps and not failed_steps else "partial" if executed_steps else "failed"
        return AnalysisResult(
            plan=plan,
            status=status,
            insights=insights,
            evidence=evidence,
            limitations=list(dict.fromkeys(limitations)),
            executed_steps=executed_steps,
            failed_steps=failed_steps,
            metadata={"sql_source": "governed_metric_context", "external_llm_used": False},
        )

    def _attach_governed_sql(self, plan: AnalysisPlan, metric: MetricContext) -> AnalysisPlan:
        steps: list[AnalysisStep] = []
        warnings = list(plan.warnings)
        for step in plan.steps:
            if not step.executable:
                steps.append(step)
                continue
            try:
                sql = self.query_builder.build_comparison(metric, step.dimension)
                steps.append(step.model_copy(update={"sql": sql}))
            except ValueError as exc:
                steps.append(step.model_copy(update={"executable": False}))
                warnings.append(f"⚠️ {exc}")
        return plan.model_copy(update={"steps": steps, "warnings": list(dict.fromkeys(warnings))})

    def _rows_to_evidence(
        self, step: AnalysisStep, columns: list[str], rows: list[list[Any]],
    ) -> list[ContributionEvidence]:
        indexes = {name: index for index, name in enumerate(columns)}
        required = {"dimension_value", "current_value", "baseline_value"}
        if not required <= indexes.keys():
            raise ValueError("分析查询结果缺少标准字段")
        current = {
            str(row[indexes["dimension_value"]]): float(row[indexes["current_value"]] or 0)
            for row in rows
        }
        baseline = {
            str(row[indexes["dimension_value"]]): float(row[indexes["baseline_value"]] or 0)
            for row in rows
        }
        dimension = step.dimension or "total"
        return [ContributionEvidence(dimension=dimension, **row) for row in self.contribution.calculate(current, baseline)]

    @staticmethod
    def _insights_for_step(step: AnalysisStep, evidence: list[ContributionEvidence]) -> list[Insight]:
        if not evidence:
            return []
        if step.operation == "total_comparison":
            row = evidence[0]
            return [Insight(
                kind="fact",
                title="指标整体变化",
                description=f"当前值 {row.current:.2f}，基准值 {row.baseline:.2f}，变化 {row.change:.2f}",
                change=row.change,
                evidence_step=step.order,
            )]
        declining = [row for row in evidence if row.change < 0]
        if not declining:
            return []
        driver = min(declining, key=lambda row: row.change)
        return [Insight(
            kind="driver",
            title=f"{step.dimension} 主要下降来源",
            description=(
                f"{driver.dimension_value} 下降 {abs(driver.change):.2f}，"
                f"对该维度总变化的贡献为 {driver.contribution:.2%}"
            ),
            dimension=step.dimension,
            dimension_value=driver.dimension_value,
            change=driver.change,
            contribution=driver.contribution,
            evidence_step=step.order,
        )]
