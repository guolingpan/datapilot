"""
数仓需求落地 Skill — 对已有数仓表的改造需求自动生成修改 ETL SQL + 部署指引。

意图触发条件：用户提到具体表名 + 改造操作（加字段/加 JOIN/改口径等）。

SSE 事件流：
  thinking → thinking(目标表确认) → thinking(血缘上下文)
  → sql(修改后 ETL SQL) → thinking(部署说明) → done
"""
from __future__ import annotations

import logging
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill, LLMError
from backend.agent.prompts import (
    DW_REQUIREMENT_TABLE_EXTRACT_PROMPT,
    DW_REQUIREMENT_SQL_PROMPT,
    DW_REQUIREMENT_DEPLOY_PROMPT,
)
from backend.models.sse_event import SqlGeneratedData, SSEEventType, make_sse_message

logger = logging.getLogger(__name__)


class DWRequirementSkill(BaseSkill):
    intent = "dw_requirement"

    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:

        # ── Step 1: Extract target table ─────────────────────────────────────
        yield self._thinking("正在从需求描述中识别目标改造表...")
        try:
            tables_raw = await self._call_llm(
                [{"role": "user", "content": DW_REQUIREMENT_TABLE_EXTRACT_PROMPT.format(question=question)}],
                temperature=0.0, max_tokens=100,
            )
        except LLMError as exc:
            yield self._error(str(exc))
            return

        target_tables = [t.strip() for t in tables_raw.splitlines() if t.strip() and t.strip() != "NONE"]
        if not target_tables:
            yield self._thinking(
                "未能识别出目标表名。请在需求描述中明确指出要改造的表名，例如：\n"
                "「请在 ads.ads_sales_daily 这张表里加一个 refund_amount 字段，关联 dwd.dwd_refund_detail 取退款金额」"
            )
            return

        yield self._thinking(f"识别到目标改造表：**{', '.join(target_tables)}**")

        # ── Step 2: Fetch lineage context for target tables ───────────────────
        yield self._thinking(f"正在获取 {target_tables[0]} 的血缘上下文（ETL SQL / 上游表）...")
        lineage_context = await self._fetch_lineage_context(target_tables[0])

        if lineage_context:
            yield self._thinking(f"血缘上下文已获取，包含 {len(lineage_context)} 字符的 ETL 信息。")
        else:
            yield self._thinking("未找到血缘文档，将基于需求描述直接生成改造 SQL。")
            lineage_context = f"目标表：{', '.join(target_tables)}\n（暂无血缘文档，请在生成 SQL 后人工核对上游依赖）"

        # ── Step 3: Generate modified ETL SQL ────────────────────────────────
        yield self._thinking("正在生成改造后的 ETL SQL...")
        try:
            modified_sql = await self._call_llm(
                [{"role": "user", "content": DW_REQUIREMENT_SQL_PROMPT.format(
                    requirement=question,
                    lineage_context=lineage_context[:3000],
                )}],
                temperature=0.1, max_tokens=2000,
            )
        except LLMError as exc:
            yield self._error(str(exc))
            return

        modified_sql = modified_sql.strip()
        if modified_sql:
            yield make_sse_message(SSEEventType.SQL, SqlGeneratedData(sql=modified_sql, dialect="starrocks"))

        # ── Step 4: Deployment guidance ───────────────────────────────────────
        yield self._thinking("正在生成改动说明和验证 SQL...")
        table_info = "\n".join(f"- {t}" for t in target_tables)
        try:
            deploy_guide = await self._call_llm(
                [{"role": "user", "content": DW_REQUIREMENT_DEPLOY_PROMPT.format(
                    requirement=question,
                    modified_sql=modified_sql or "（SQL 生成失败）",
                    table_info=table_info,
                )}],
                temperature=0.2, max_tokens=1000,
            )
        except LLMError as exc:
            yield self._error(str(exc))
            return

        yield self._thinking(deploy_guide)

    # ── Helpers ───────────────────────────────────────────────────────────────

    async def _fetch_lineage_context(self, table_name: str) -> str:
        """
        Attempt to retrieve ETL SQL / lineage docs for the target table.
        Tries Vanna vector store first, then Neo4j lineage store.
        """
        context_parts: List[str] = []

        # 1. Try Vanna vector store (SQL + DOC collections)
        try:
            result = await self._vanna.query_metric_lineage(table_name)
            if result.get("lineage_doc"):
                context_parts.append(f"## 血缘文档\n{result['lineage_doc'][:1500]}")
            if result.get("cte_sql"):
                sqls = "\n\n".join(result["cte_sql"][:2])
                context_parts.append(f"## 相关 ETL SQL\n```sql\n{sqls}\n```")
        except Exception as exc:
            logger.debug("Vanna lineage query failed: %s", exc)

        # 2. Try Neo4j — get upstream tables
        if not context_parts:
            try:
                from backend.db.lineage_store import get_lineage_store
                store = get_lineage_store()
                if store:
                    node_id = f"sr:{table_name}" if "." not in table_name else f"sr:{table_name}"
                    neighbors = await store.get_neighbors(node_id, depth=2, direction="upstream")
                    if neighbors and neighbors.get("nodes"):
                        node_names = [n.get("name", "") for n in neighbors["nodes"][:10]]
                        context_parts.append(f"## 上游依赖表（Neo4j）\n{', '.join(node_names)}")
            except Exception as exc:
                logger.debug("Neo4j lineage query failed: %s", exc)

        return "\n\n".join(context_parts)
