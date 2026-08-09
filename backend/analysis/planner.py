from __future__ import annotations

from backend.context.schemas import DataContext

from .schemas import AnalysisPlan, AnalysisStep


CORE_DIMENSIONS = ("country_code", "platform", "channel")


class AnalysisPlanner:
    """Deterministic v1: total comparison plus independent governed dimensions."""

    def plan(self, question: str, context: DataContext) -> AnalysisPlan:
        metric = context.metrics[0] if context.metrics else None
        if not metric:
            return AnalysisPlan(
                question=question,
                baseline="最近完整日与前一完整日；具体业务时区 ⚠️ 待确认",
                steps=[],
                warnings=["⚠️ 未识别到已发布指标，不能构造或执行分析 SQL"],
            )

        supported = set(metric.dimensions)
        steps = [AnalysisStep(
            order=1,
            operation="total_comparison",
            description="比较最近完整日与前一完整日的指标整体变化",
            executable=True,
        )]
        order = 2
        for dimension in CORE_DIMENSIONS:
            if dimension in supported:
                steps.append(AnalysisStep(
                    order=order,
                    operation="dimension_breakdown",
                    dimension=dimension,
                    description=f"按 {dimension} 独立分解变化并计算贡献",
                    executable=True,
                ))
                order += 1
        steps.extend([
            AnalysisStep(
                order=order,
                operation="contribution",
                description="基于查询结果在本地计算各维度变化贡献",
            ),
            AnalysisStep(
                order=order + 1,
                operation="summary",
                description="输出整体事实、主要下降来源和分析限制",
            ),
        ])
        warnings = [
            f"⚠️ 指标 {metric.display_name} 未声明核心维度 `{dimension}`，本次不执行该维度分解"
            for dimension in CORE_DIMENSIONS if dimension not in supported
        ]
        return AnalysisPlan(
            question=question,
            metric_key=metric.metric_key,
            metric_display_name=metric.display_name,
            source_table=metric.source_table,
            metric_formula=metric.formula,
            baseline=(
                f"按 {metric.default_comparison} 比较最近两个完整日；"
                f"时区 {metric.timezone}，数据新鲜度 {metric.freshness}，日期字段 {metric.date_column}"
            ),
            steps=steps,
            warnings=warnings,
        )
