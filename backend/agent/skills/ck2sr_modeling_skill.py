"""
CK→SR 数仓建模 Skill — ClickHouse SQL 迁移到 StarRocks 的四步流水线。

意图触发条件：用户粘贴了 ClickHouse SQL，或明确提到 CK→SR 迁移/建模。

SSE 事件流：
  thinking → thinking(表提取结果) → thinking(SR对应表建议)
  → thinking(建模方案) → sql(SR SQL) → thinking(部署清单) → done
"""
from __future__ import annotations

import logging
import re
from typing import Any, AsyncGenerator, Dict, List, Optional

from backend.agent.base_skill import BaseSkill, LLMError
from backend.agent.prompts import (
    CK_TABLE_EXTRACT_PROMPT,
    CK_SIMILAR_TABLE_SUGGEST_PROMPT,
    CK_MODELING_GUIDE_PROMPT,
    CK2SR_MODELING_SPEC,
    CK2SR_SQL_CONVERT_PROMPT,
    DEPLOY_CHECKLIST_PROMPT,
)
from backend.models.sse_event import SqlGeneratedData, SSEEventType, make_sse_message

logger = logging.getLogger(__name__)


class CK2SRModelingSkill(BaseSkill):
    intent = "ck2sr_modeling"

    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:

        ck_sql = _extract_sql_block(question) or question

        # ── Step 1: Extract CK table names ───────────────────────────────────
        yield self._thinking("正在识别 ClickHouse SQL 中的表名...")
        try:
            ck_tables_raw = await self._call_llm(
                [{"role": "user", "content": CK_TABLE_EXTRACT_PROMPT.format(ck_sql=ck_sql)}],
                temperature=0.0, max_tokens=200,
            )
        except LLMError as exc:
            yield self._error(str(exc))
            return

        ck_tables = _parse_table_list(ck_tables_raw)
        if not ck_tables or ck_tables == ["NONE"]:
            yield self._thinking("未识别到 ClickHouse 表名，请确认输入中包含完整的 CK SQL。")
            return
        yield self._thinking(f"识别到 CK 表：{', '.join(ck_tables)}")

        # ── Step 2: Find similar SR tables ───────────────────────────────────
        yield self._thinking("正在从 StarRocks 中查找对应的表...")
        sr_tables: List[str] = []
        try:
            all_tables = await self._starrocks.list_all_tables()
            sr_tables = all_tables or []
        except Exception as exc:
            logger.warning("Unable to list SR tables: %s", exc)

        table_mapping: Dict[str, Optional[str]] = {t: None for t in ck_tables}
        mapping_text = "（StarRocks 不可用，无法自动匹配）"

        if sr_tables:
            sr_list_str = "\n".join(sr_tables[:300])
            try:
                mapping_raw = await self._call_llm(
                    [{"role": "user", "content": CK_SIMILAR_TABLE_SUGGEST_PROMPT.format(
                        ck_tables="\n".join(ck_tables),
                        sr_tables=sr_list_str,
                    )}],
                    temperature=0.1, max_tokens=800,
                )
                mapping_text = mapping_raw
                table_mapping = _parse_table_mapping(mapping_raw, ck_tables)
            except LLMError as exc:
                yield self._error(str(exc))
                return

        yield self._thinking(f"SR 表匹配建议：\n\n{mapping_text}")

        # ── Step 3: Generate modeling plan (DDL + Flink/DS) ──────────────────
        yield self._thinking("正在生成 StarRocks 建模方案（DDL + 调度 SQL）...")
        try:
            modeling_plan = await self._call_llm(
                [{"role": "user", "content": CK_MODELING_GUIDE_PROMPT.format(
                    modeling_spec=CK2SR_MODELING_SPEC,
                    ck_tables="\n".join(ck_tables),
                    business_desc=question[:500],
                )}],
                temperature=0.2, max_tokens=2000,
            )
        except LLMError as exc:
            yield self._error(str(exc))
            return

        yield self._thinking(f"建模方案：\n\n{modeling_plan}")

        # ── Step 4: Convert CK SQL → SR SQL ──────────────────────────────────
        yield self._thinking("正在将 ClickHouse SQL 转写为 StarRocks SQL...")
        mapping_lines = "\n".join(
            f"- {ck} → {sr or '（需新建）'}" for ck, sr in table_mapping.items()
        )
        try:
            sr_sql = await self._call_llm(
                [{"role": "user", "content": CK2SR_SQL_CONVERT_PROMPT.format(
                    table_mapping=mapping_lines,
                    ck_sql=ck_sql,
                )}],
                temperature=0.1, max_tokens=1500,
            )
        except LLMError as exc:
            yield self._error(str(exc))
            return

        sr_sql = sr_sql.strip()
        if sr_sql:
            yield make_sse_message(SSEEventType.SQL, SqlGeneratedData(sql=sr_sql, dialect="starrocks"))

        # ── Step 5: Deployment checklist ─────────────────────────────────────
        yield self._thinking("正在生成部署清单...")
        table_info = "\n".join(
            f"- {ck} → SR: {sr or '（需新建）'}" for ck, sr in table_mapping.items()
        )
        try:
            checklist = await self._call_llm(
                [{"role": "user", "content": DEPLOY_CHECKLIST_PROMPT.format(
                    sr_sql=sr_sql or "（无 SQL）",
                    table_info=table_info,
                )}],
                temperature=0.2, max_tokens=1200,
            )
        except LLMError as exc:
            yield self._error(str(exc))
            return

        yield self._thinking(f"部署清单：\n\n{checklist}")


# ── Helpers ───────────────────────────────────────────────────────────────────

def _extract_sql_block(text: str) -> str:
    """Extract first SQL code block from markdown text."""
    m = re.search(r"```(?:sql)?\s*([\s\S]*?)```", text, re.IGNORECASE)
    return m.group(1).strip() if m else ""


def _parse_table_list(raw: str) -> List[str]:
    lines = [l.strip() for l in raw.splitlines() if l.strip() and l.strip() != "NONE"]
    return lines or ["NONE"]


def _parse_table_mapping(raw: str, ck_tables: List[str]) -> Dict[str, Optional[str]]:
    """Parse 'CK表: x / SR对应表: y' format into a dict."""
    mapping: Dict[str, Optional[str]] = {t: None for t in ck_tables}
    current_ck: Optional[str] = None
    for line in raw.splitlines():
        line = line.strip()
        if line.startswith("CK表:"):
            current_ck = line.replace("CK表:", "").strip().split()[0]
        elif line.startswith("SR对应表:") and current_ck:
            sr = line.replace("SR对应表:", "").strip().split()[0]
            mapping[current_ck] = sr if sr not in ("NONE", "无") else None
    return mapping
