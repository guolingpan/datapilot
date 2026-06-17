"""
Schema Explorer Skill — Query StarRocks metadata to answer schema questions.

Handles questions like:
  - "有哪些表？" / "dwm 层有什么表？"
  - "user_active 表结构是什么？" / "xxx 表有哪些字段？"

SSE event flow:
  thinking → summary → done
"""
from __future__ import annotations

import logging
import re
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill, LLMError
from backend.agent.prompts import SCHEMA_SYSTEM_PROMPT, TABLE_EXTRACTION_PROMPT
from backend.models.sse_event import SSEEventType, SummaryData, make_sse_message

logger = logging.getLogger(__name__)


class SchemaSkill(BaseSkill):
    intent = "schema"

    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        yield self._thinking("正在查询数仓元数据...")

        # Try to extract specific table names from the question
        table_names = await self._extract_table_names(question)

        metadata_parts: List[str] = []

        if table_names:
            # User asked about specific tables — get DDL / DESC
            for table in table_names:
                try:
                    ddl = await self._starrocks.get_create_table_ddl(table)
                    if ddl:
                        metadata_parts.append(f"### 表 {table} 的 DDL\n```sql\n{ddl}\n```")
                    else:
                        metadata_parts.append(f"### 表 {table}\n未找到该表。")
                except Exception as exc:
                    metadata_parts.append(f"### 表 {table}\n查询失败: {exc}")
        else:
            # User asked generally — list tables, optionally filtered by schema/layer keyword
            layer_filter = _extract_layer_keyword(question)
            try:
                if hasattr(self._starrocks, 'get_databases'):
                    all_dbs = await self._starrocks.get_databases()
                    system_dbs = {'information_schema', 'mysql', 'sys', '__internal_schema'}
                    user_dbs = [db for db in all_dbs if db not in system_dbs]

                    if layer_filter:
                        # Filter databases by layer keyword
                        user_dbs = [
                            db for db in user_dbs
                            if layer_filter.lower() in db.lower()
                        ]

                    for db in user_dbs:
                        try:
                            tables = await self._starrocks.get_tables(database=db)
                            if tables:
                                table_list = "\n".join(f"  - {t}" for t in tables[:50])
                                metadata_parts.append(
                                    f"### 数据库 {db}（共 {len(tables)} 张表）\n{table_list}"
                                )
                        except Exception:
                            pass
                else:
                    tables = await self._starrocks.get_tables()
                    if layer_filter:
                        tables = [t for t in tables if layer_filter.lower() in t.lower()]
                    table_list = "\n".join(f"  - {t}" for t in tables[:100])
                    metadata_parts.append(f"### 表列表（共 {len(tables)} 张）\n{table_list}")
            except Exception as exc:
                yield self._error(f"查询表列表失败: {exc}")
                return

        if not metadata_parts:
            yield make_sse_message(
                SSEEventType.SUMMARY,
                SummaryData(text="未查询到相关表信息，请检查数仓连接配置或表名拼写。"),
            )
            return

        metadata_text = "\n\n".join(metadata_parts)

        # Use LLM to wrap the metadata into a natural language answer
        prompt = SCHEMA_SYSTEM_PROMPT.format(metadata=metadata_text)
        messages = [{"role": "system", "content": prompt}]
        messages.extend(context[-4:])
        messages.append({"role": "user", "content": question})

        try:
            answer = await self._call_llm(messages, temperature=0.3)
            yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text=answer))
        except Exception as exc:
            yield make_sse_message(
                SSEEventType.SUMMARY,
                SummaryData(text=f"元数据查询结果：\n\n{metadata_text}"),
            )

    async def _extract_table_names(self, user_message: str) -> List[str]:
        # Fast path: schema.table or snake_case_table patterns (no LLM needed)
        schema_table = re.findall(r'\b[a-z][a-z0-9_]*\.[a-z][a-z0-9_]*\b', user_message.lower())
        if schema_table:
            return schema_table
        snake_tables = re.findall(r'\b[a-z][a-z0-9]*(?:_[a-z0-9]+){2,}\b', user_message.lower())
        if snake_tables:
            return snake_tables

        # LLM fallback: use intent model (flash) to avoid reasoning-mode truncation
        intent_model = self._settings.llm_intent_model or self._settings.llm_model
        prompt = TABLE_EXTRACTION_PROMPT.format(user_input=user_message)
        try:
            response = await self._call_llm(
                [{"role": "user", "content": prompt}],
                temperature=0.0,
                max_tokens=200,
                model=intent_model,
            )
            lines = [l.strip() for l in response.splitlines() if l.strip()]
            return [l for l in lines if "." in l or "_" in l]
        except Exception:
            return []


def _extract_layer_keyword(question: str) -> str:
    """Extract data warehouse layer keyword from question (ods/dwd/dwm/dws/ads/dim)."""
    q = question.lower()
    for layer in ("ods", "dwd", "dwm", "dws", "ads", "dim"):
        if layer in q:
            return layer
    return ""
