"""
Alert Skill — 告警查询与汇总。

意图触发条件：用户询问告警、监控信息（"今天有什么告警"、"最近的告警"等）。

当前实现：从 StarRocks 查询告警相关表（如有），否则返回指引。
SSE 事件流：thinking → thinking(结果) → done
"""
from __future__ import annotations

import logging
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill, LLMError
from backend.models.sse_event import QueryResultData, SSEEventType, make_sse_message

logger = logging.getLogger(__name__)

# 常见的告警表名关键词，用于在 StarRocks 中搜索
_ALERT_TABLE_KEYWORDS = ("alert", "alarm", "monitor", "告警", "监控", "incident")


class AlertSkill(BaseSkill):
    intent = "alert"

    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:

        yield self._thinking("正在查询告警信息...")

        # Try to find alert tables in StarRocks
        alert_tables: List[str] = []
        try:
            all_tables = await self._starrocks.list_all_tables()
            alert_tables = [
                t for t in (all_tables or [])
                if any(kw in t.lower() for kw in _ALERT_TABLE_KEYWORDS)
            ]
        except Exception as exc:
            logger.debug("Failed to list tables for alert search: %s", exc)

        if not alert_tables:
            # No alert tables found — fall back to LLM guidance
            messages = [
                {"role": "system", "content": (
                    "你是一位数仓运维专家，用户询问告警信息。"
                    "当前系统未发现专用告警表，请给出排查告警的通用建议（DolphinScheduler/StarRocks监控/Flink告警等）。"
                    "回答要简洁，不超过5条要点。"
                )},
                *context[-4:],
                {"role": "user", "content": question},
            ]
            try:
                answer = await self._call_llm(messages, temperature=0.5)
                yield self._thinking(answer)
            except LLMError as exc:
                yield self._error(str(exc))
            return

        # Alert tables found — let LLM generate a query
        yield self._thinking(f"发现告警相关表：{', '.join(alert_tables[:5])}，正在生成查询...")

        table_list = "\n".join(f"- {t}" for t in alert_tables[:10])
        messages = [
            {"role": "system", "content": (
                f"你是一位 StarRocks SQL 专家。以下是数仓中的告警相关表：\n{table_list}\n\n"
                "请根据用户问题生成一条 StarRocks SELECT 查询（只返回 SQL，不要解释）。"
                "如果无法判断具体查哪张表，返回：-- 需要更多信息: <说明>"
            )},
            {"role": "user", "content": question},
        ]
        try:
            sql = await self._call_llm(messages, temperature=0.0, max_tokens=300)
        except LLMError as exc:
            yield self._error(str(exc))
            return

        sql = sql.strip()
        if sql.startswith("--"):
            yield self._thinking(sql)
            return

        # Execute the alert query
        yield self._thinking("正在查询告警数据...")
        try:
            from backend.services.sql_safety import inject_limit_if_missing
            sql = inject_limit_if_missing(sql, limit=100)
            columns, rows = await self._starrocks.execute_query(sql, max_rows=100)
            yield make_sse_message(
                SSEEventType.RESULT,
                QueryResultData(columns=columns, rows=rows, total=len(rows), truncated=len(rows) >= 100),
            )
        except Exception as exc:
            yield self._error(f"告警查询失败：{exc}")
