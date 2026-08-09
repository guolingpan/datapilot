from __future__ import annotations

import asyncio
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill
from backend.expert import ExpertService
from backend.models.sse_event import (
    ErrorData, ExpertProgressData, SSEEventType, SummaryData, make_sse_message,
)


class ExpertAnalysisSkill(BaseSkill):
    intent = "expert_analysis"

    async def handle(
        self, question: str, context: List[Dict[str, str]], session_id: str = "", **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        yield self._thinking("Expert Mode 已启动：正在制定受治理的数据调查计划...")
        if self._settings.starrocks_offline_mode:
            yield make_sse_message(SSEEventType.ERROR, ErrorData(
                code="EXPERT_DATABASE_OFFLINE",
                message="Expert Mode 需要 StarRocks 执行受治理的对比与下钻；当前为离线模式。",
            ))
            return
        try:
            queue: asyncio.Queue[dict[str, Any]] = asyncio.Queue()

            async def progress(payload: dict[str, Any]) -> None:
                await queue.put(payload)

            task = asyncio.create_task(
                ExpertService(self._starrocks, settings=self._settings).analyze(
                    question, progress_callback=progress,
                )
            )
            while not task.done() or not queue.empty():
                try:
                    payload = await asyncio.wait_for(queue.get(), timeout=0.1)
                    yield make_sse_message(
                        SSEEventType.EXPERT, ExpertProgressData.model_validate(payload),
                    )
                except asyncio.TimeoutError:
                    continue
            result = await task
        except asyncio.TimeoutError:
            yield make_sse_message(SSEEventType.ERROR, ErrorData(
                code="EXPERT_TIMEOUT", message="专家调查达到时间上限，已安全终止。",
            ))
            return
        except Exception as exc:
            yield make_sse_message(SSEEventType.ERROR, ErrorData(
                code="EXPERT_FAILED", message=f"专家调查失败：{str(exc)[:240]}",
            ))
            return

        plan_lines = ["## Analysis Plan", ""]
        for todo in result.plan.todos:
            mark = "✓" if todo.status == "completed" else "○" if todo.status == "pending" else "!"
            plan_lines.append(f"- {mark} {todo.description}")
        plan_lines.extend(["", "## Tool Trace", ""])
        plan_lines.extend(
            f"- `{item.tool}` · {item.status} · {item.output_summary} · {item.latency_ms:.2f}ms"
            for item in result.tool_trace
        )
        plan_lines.extend([
            "", "## 结论", "", result.insight.summary,
            "", f"- **证据充分度**：{result.insight.confidence}",
        ])
        if result.insight.evidence:
            plan_lines.extend(["", "### Evidence Chain", ""])
            plan_lines.extend(f"- {item.statement}（{item.source}）" for item in result.insight.evidence)
        if result.insight.suggestions:
            plan_lines.extend(["", "### 建议", ""])
            plan_lines.extend(f"- {item}" for item in result.insight.suggestions)
        if result.insight.unresolved_questions:
            plan_lines.extend(["", "### 未确认事项", ""])
            plan_lines.extend(f"- ⚠️ {item}" for item in result.insight.unresolved_questions)
        plan_lines.extend([
            "", f"执行状态：`{result.status}`；步骤 {result.steps_used}；"
            f"工具调用 {result.tool_calls_used}；Replan {result.replan_count}；总耗时 {result.elapsed_ms:.2f}ms。",
            "聚合结果仅在本地做确定性计算，未发送给外部 LLM。",
        ])
        yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text="\n".join(plan_lines)))
