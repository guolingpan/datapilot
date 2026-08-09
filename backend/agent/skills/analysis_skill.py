from __future__ import annotations

from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill
from backend.analysis import AnalysisService
from backend.models.sse_event import SSEEventType, SummaryData, make_sse_message


class AnalysisSkill(BaseSkill):
    intent = "analysis"

    async def handle(
        self, question: str, context: List[Dict[str, str]], session_id: str = "", **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        yield self._thinking("正在解析受治理指标并构造确定性分析计划...")
        service = AnalysisService()
        result = await service.execute(
            question,
            self._starrocks,
            offline=self._settings.starrocks_offline_mode,
        )
        plan = result.plan
        lines = [
            "## 分析计划", "",
            f"- **指标**：`{plan.metric_key}`（{plan.metric_display_name}）"
            if plan.metric_key else "- **指标**：⚠️ 待确认",
            f"- **来源表**：`{plan.source_table}`" if plan.source_table else "- **来源表**：⚠️ 待确认",
            f"- **受治理公式**：`{plan.metric_formula}`" if plan.metric_formula else "- **受治理公式**：⚠️ 待确认",
            f"- **比较基准**：{plan.baseline}",
            "- **执行策略**：整体比较后，对已声明的核心维度分别独立分解", "",
        ]
        for step in plan.steps:
            dimension = f"（`{step.dimension}`）" if step.dimension else ""
            state = "可执行" if step.executable and step.sql else "本地计算"
            lines.append(f"{step.order}. {step.description}{dimension} [{state}]")

        lines.extend(["", "### 执行结果", "", f"- 状态：`{result.status}`"])
        if result.insights:
            lines.extend(["", "### 结构化洞察", ""])
            lines.extend(f"- **{insight.title}**：{insight.description}" for insight in result.insights)
        if result.evidence:
            lines.extend(["", "### 主要证据", ""])
            for row in result.evidence[:15]:
                lines.append(
                    f"- [{row.dimension}] {row.dimension_value}：当前 {row.current:.2f}，"
                    f"基准 {row.baseline:.2f}，变化 {row.change:.2f}，贡献 {row.contribution:.2%}"
                )
        if result.limitations:
            lines.extend(["", "### 限制", "", *[f"- ⚠️ {item}" for item in result.limitations]])
        lines.append("- SQL 仅由 Metric Context 构造；结果仅在本地计算，未发送给外部 LLM。")
        yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text="\n".join(lines)))
