from __future__ import annotations

from backend.context.schemas import DataContext

from .schemas import AnalysisPlan, AnalysisStep


class AnalysisPlanner:
    """Deterministic first version: total → trend → country → platform → channel."""

    def plan(self, question: str, context: DataContext) -> AnalysisPlan:
        metric = context.metrics[0] if context.metrics else None
        steps = [
            AnalysisStep(order=1, operation="baseline", description="确认分析指标、当前周期和对比基准"),
            AnalysisStep(order=2, operation="trend", dimension="dt", description="检查指标的时间趋势与变化发生点"),
            AnalysisStep(order=3, operation="drilldown", dimension="country_code", description="按国家计算变化贡献"),
            AnalysisStep(order=4, operation="drilldown", dimension="platform", description="对主要变化国家继续按平台拆解"),
            AnalysisStep(order=5, operation="drilldown", dimension="channel", description="对主要变化平台继续按渠道拆解"),
            AnalysisStep(order=6, operation="summary", description="汇总事实、发现、假设、建议与限制"),
        ]
        supported = set(metric.dimensions if metric else [])
        warnings = [
            f"⚠️ 指标 {metric.display_name} 未声明维度 `{step.dimension}`，该层下钻需确认替代表"
            for step in steps if step.dimension and step.dimension != "dt" and step.dimension not in supported
        ]
        if not metric:
            warnings.append("⚠️ 未识别到已发布指标，不能执行分析")
        return AnalysisPlan(
            question=question,
            metric_key=metric.metric_key if metric else None,
            baseline="默认比较最近完整日与前一完整日；具体时区 ⚠️ 待确认",
            steps=steps,
            warnings=warnings,
        )
