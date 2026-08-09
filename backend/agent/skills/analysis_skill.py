from __future__ import annotations

import asyncio
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill
from backend.analysis import AnalysisService
from backend.models.sse_event import SSEEventType, SummaryData, make_sse_message


class AnalysisSkill(BaseSkill):
    intent = "analysis"

    async def handle(
        self, question: str, context: List[Dict[str, str]], session_id: str = "", **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        yield self._thinking("正在解析指标口径并制定可复现的分析路径...")
        service = AnalysisService()
        plan, data_context, queries = service.build_queries(question)
        lines = ["## 分析计划", "", f"- **指标**：`{plan.metric_key}`" if plan.metric_key else "- **指标**：⚠️ 待确认",
                 f"- **比较基准**：{plan.baseline}", ""]
        for step in plan.steps:
            dimension = f"（`{step.dimension}`）" if step.dimension else ""
            lines.append(f"{step.order}. {step.description}{dimension}")
        if plan.warnings:
            lines.extend(["", "### 当前限制", "", *[f"- {warning}" for warning in plan.warnings]])
        lines.extend(["", "### 执行状态", "", "- 已完成指标、候选表和下钻维度规划。"])
        if self._settings.starrocks_offline_mode:
            lines.append("- StarRocks 当前配置为离线模式，因此没有执行查询，也不会生成虚构的数据结论。")
        elif not queries:
            lines.append("- 没有可执行的已发布指标查询；请先完成指标治理。")
        else:
            yield self._thinking(f"已生成 {len(queries)} 条受治理只读查询，正在 StarRocks 执行...")
            facts: list[str] = []
            findings: list[str] = []
            limitations: list[str] = []
            for label, sql in queries:
                try:
                    ok, error, explain_warnings = await asyncio.wait_for(
                        self._starrocks.explain_query(sql), timeout=15,
                    )
                    if not ok:
                        limitations.append(f"{label} 查询未通过 EXPLAIN：{error[:160]}")
                        continue
                    if any("笛卡尔积" in warning or "CROSS JOIN" in warning.upper()
                           for warning in explain_warnings):
                        limitations.append(f"{label} 查询因笛卡尔积风险被阻断")
                        continue
                    columns, rows = await asyncio.wait_for(
                        self._starrocks.execute_query(sql, max_rows=200), timeout=20,
                    )
                    indexes = {name: index for index, name in enumerate(columns)}
                    current = {
                        str(row[indexes["dimension_value"]]): float(row[indexes["current_value"]] or 0)
                        for row in rows
                    }
                    baseline = {
                        str(row[indexes["dimension_value"]]): float(row[indexes["baseline_value"]] or 0)
                        for row in rows
                    }
                    report = service.analyze_contributions(current, baseline)
                    facts.extend(f"[{label}] {item}" for item in report.facts)
                    findings.extend(f"[{label}] {item}" for item in report.findings)
                except asyncio.TimeoutError:
                    limitations.append(f"{label} 查询超过安全时限，已终止等待")
                except Exception as exc:
                    limitations.append(f"{label} 查询失败：{str(exc)[:160]}")
            if facts:
                lines.extend(["", "### 已验证事实", "", *[f"- {item}" for item in facts[:15]]])
            if findings:
                lines.extend(["", "### 本地计算发现", "", *[f"- {item}" for item in findings[:8]]])
            if limitations:
                lines.extend(["", "### 执行限制", "", *[f"- ⚠️ {item}" for item in limitations]])
            lines.append("- 查询结果仅在本地 Python 中计算，没有发送给外部 LLM。")
        yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text="\n".join(lines)))
