"""
SQL Explain Skill — Extract SQL from user input → EXPLAIN → LLM analysis.

Handles questions like:
  - "帮我看看这个 SQL"
  - "这个查询为什么慢？SELECT ..."
  - "分析一下执行计划"

SSE event flow:
  thinking → sql_generated → thinking(analysis) → done
"""
from __future__ import annotations

import logging
import re
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill, LLMError
from backend.agent.prompts import SQL_EXPLAIN_SYSTEM_PROMPT
from backend.models.sse_event import (
    SqlGeneratedData,
    SSEEventType,
    make_sse_message,
)
from backend.services.sql_safety import is_readonly_sql

logger = logging.getLogger(__name__)


class SQLExplainSkill(BaseSkill):
    intent = "sql_explain"

    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        yield self._thinking("正在提取 SQL 语句...")

        sql = _extract_sql_from_text(question)
        if not sql:
            yield self._thinking(
                "未在您的输入中识别到 SQL 语句。请将要分析的 SQL 粘贴到消息中，例如：\n"
                "帮我分析这个 SQL：SELECT dt, count(*) FROM dwm.xxx WHERE dt >= '2024-01-01' GROUP BY dt"
            )
            return

        # Show the extracted SQL
        yield make_sse_message(
            SSEEventType.SQL,
            SqlGeneratedData(sql=sql, dialect="starrocks"),
        )

        # Safety check — only EXPLAIN readonly SQL
        if not is_readonly_sql(sql, dialect="mysql"):
            yield self._error("该 SQL 包含写操作，系统只分析只读查询（SELECT/SHOW）。")
            return

        # Run EXPLAIN on StarRocks
        yield self._thinking("正在获取 EXPLAIN 执行计划...")
        explain_text = ""
        try:
            ok, err_msg, warnings = await self._starrocks.explain_query(sql)
            if ok:
                # Get the actual EXPLAIN output
                try:
                    columns, rows = await self._starrocks.execute_query(
                        f"EXPLAIN {sql}", max_rows=200
                    )
                    explain_text = "\n".join(
                        " | ".join(str(v) for v in row) for row in rows
                    )
                except Exception:
                    explain_text = "EXPLAIN 执行成功但未获取到详细计划。"
                for w in warnings:
                    explain_text += f"\n⚠️ {w}"
            else:
                explain_text = f"EXPLAIN 失败: {err_msg}"
        except Exception as exc:
            explain_text = f"无法连接 StarRocks 执行 EXPLAIN: {exc}\n（将仅基于 SQL 文本分析）"

        # LLM analysis
        yield self._thinking("正在分析 SQL 并生成优化建议...")
        prompt = SQL_EXPLAIN_SYSTEM_PROMPT.format(sql=sql, explain_result=explain_text or "无法获取")
        messages = [{"role": "system", "content": prompt}]
        messages.extend(context[-4:])
        messages.append({"role": "user", "content": question})

        try:
            answer = await self._call_llm(messages, temperature=0.3)
            yield self._thinking(answer)
        except Exception as exc:
            yield self._error(f"分析失败: {exc}")


def _extract_sql_from_text(text: str) -> str:
    """Extract SQL from user input — supports code blocks and inline SQL."""
    # Try ```sql ... ``` blocks first
    blocks = re.findall(r"```sql\s*([\s\S]*?)```", text, re.IGNORECASE)
    if blocks:
        return blocks[0].strip()

    # Try ``` ... ``` blocks (no sql tag)
    blocks = re.findall(r"```\s*([\s\S]*?)```", text)
    if blocks:
        candidate = blocks[0].strip()
        if candidate.upper().startswith(("SELECT", "WITH", "SHOW", "EXPLAIN")):
            return candidate

    # Try to find inline SQL (lines starting with SQL keywords)
    sql_lines: list[str] = []
    in_sql = False
    for line in text.splitlines():
        stripped = line.strip()
        upper = stripped.upper()
        if not in_sql and any(upper.startswith(kw) for kw in ("SELECT ", "WITH ", "SHOW ", "EXPLAIN ")):
            in_sql = True
        if in_sql:
            # Stop if we hit a clearly non-SQL line
            if stripped and not any(c in upper for c in (
                "SELECT", "FROM", "WHERE", "JOIN", "GROUP", "ORDER", "LIMIT",
                "HAVING", "UNION", "WITH", "AS", "ON", "AND", "OR", "IN",
                "BETWEEN", "LIKE", "IS", "NOT", "NULL", "CASE", "WHEN", "THEN",
                "ELSE", "END", "COUNT", "SUM", "AVG", "MAX", "MIN", "DISTINCT",
                "SHOW", "EXPLAIN", "DESC", ",", "(", ")", "*", "=", ">", "<",
                "INTERVAL", "DATE", "BITMAP", "CONCAT", "APPROX",
            )):
                break
            sql_lines.append(stripped)

    if sql_lines:
        return "\n".join(sql_lines)

    return ""
