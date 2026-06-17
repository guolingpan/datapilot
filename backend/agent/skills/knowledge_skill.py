"""
Knowledge Management Skill — View and manage Vanna's training data via chat.

Handles questions like:
  - "知识库有多少数据？"
  - "查看训练数据"
  - "添加业务术语：日活 → dwm.dwm_user_active_1d"

SSE event flow:
  thinking → thinking(answer) → done
"""
from __future__ import annotations

import logging
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill

logger = logging.getLogger(__name__)


class KnowledgeSkill(BaseSkill):
    intent = "knowledge"

    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        yield self._thinking("正在查询知识库状态...")

        q_lower = question.lower()

        # Dispatch to sub-actions based on keywords
        if any(kw in q_lower for kw in ("状态", "多少", "统计", "查看", "status", "count")):
            async for chunk in self._show_status():
                yield chunk
        elif any(kw in q_lower for kw in ("添加", "训练", "注入", "加入", "add", "train")):
            async for chunk in self._handle_add(question):
                yield chunk
        elif any(kw in q_lower for kw in ("清空", "重置", "reset", "clear")):
            yield self._thinking(
                "知识库清空操作需要通过 API 执行，请使用以下命令：\n\n"
                "```bash\n"
                "# 重新训练知识库（推荐）\n"
                "curl -X POST http://localhost:8000/api/lineage/training/auto-ddl\n"
                "```\n\n"
                "⚠️ 注意：清空后需要重新训练 DDL 和业务术语，否则 SQL 生成准确率会下降。"
            )
        else:
            # Default: show status + usage guide
            async for chunk in self._show_status():
                yield chunk
            yield self._thinking(
                "\n**知识库管理指南：**\n"
                "- 查看状态：\"知识库有多少数据\"\n"
                "- 添加术语：\"添加业务术语：日活 对应表 dwm.dwm_user_active_1d\"\n"
                "- 自动训练：\"从 StarRocks 自动训练 DDL\"\n"
            )

    async def _show_status(self) -> AsyncGenerator[str, None]:
        """Show knowledge base statistics."""
        try:
            counts = await self._vanna.get_training_data_count()
            total = counts.get("total", 0)
            ddl = counts.get("ddl", 0)
            sql = counts.get("sql", 0)
            doc = counts.get("doc", 0)

            status_text = (
                f"**知识库统计：**\n"
                f"- 总计训练数据：**{total}** 条\n"
                f"- DDL 表结构：**{ddl}** 条\n"
                f"- SQL 示例：**{sql}** 条\n"
                f"- 业务文档：**{doc}** 条\n"
            )

            if total == 0:
                status_text += (
                    "\n⚠️ 知识库为空！建议执行以下操作提升 SQL 生成准确率：\n"
                    "1. 调用 `POST /api/lineage/training/auto-ddl` 自动注入 StarRocks DDL\n"
                    "2. 调用 `POST /api/lineage/training/glossary` 注入业务术语\n"
                    "3. 或者直接说：\"从 StarRocks 自动训练 DDL\""
                )

            yield self._thinking(status_text)
        except Exception as exc:
            yield self._error(f"查询知识库状态失败: {exc}")

    async def _handle_add(self, question: str) -> AsyncGenerator[str, None]:
        """Handle adding training data via chat."""
        q = question.lower()

        # Check if user wants auto DDL training
        if any(kw in q for kw in ("ddl", "自动", "auto", "starrocks", "schema")):
            yield self._thinking("正在从 StarRocks 自动获取 DDL 并训练...")
            try:
                ddl_map = await self._starrocks.get_all_ddls()
                if not ddl_map:
                    yield self._error(
                        f"StarRocks 数据库中未找到任何表。请检查连接配置。"
                    )
                    return

                count = await self._vanna.batch_train_ddl(list(ddl_map.values()))
                yield self._thinking(
                    f"自动训练完成！成功注入 **{count}/{len(ddl_map)}** 张表的 DDL。\n"
                    f"包含的表：{', '.join(list(ddl_map.keys())[:20])}"
                    + (f" 等共 {len(ddl_map)} 张" if len(ddl_map) > 20 else "")
                )
            except Exception as exc:
                yield self._error(f"自动训练失败: {exc}")
            return

        # Check if user wants to add a glossary term
        # Pattern: "添加术语：日活 对应表 dwm.xxx" or similar
        term, table, desc = _parse_glossary_input(question)
        if term and table:
            yield self._thinking(f"正在添加业务术语：{term} → {table}...")
            try:
                doc = f"业务术语【{term}】对应表：{table}。\n{desc}" if desc else f"业务术语【{term}】对应表：{table}。"
                await self._vanna.train_documentation(doc)
                yield self._thinking(f"已成功添加业务术语：**{term}** → `{table}`")
            except Exception as exc:
                yield self._error(f"添加失败: {exc}")
            return

        # Generic documentation training
        yield self._thinking(
            "请使用以下格式添加训练数据：\n\n"
            "**添加业务术语：**\n"
            "\"添加术语：日活 对应表 dwm.dwm_user_active_1d，dau 为 bitmap 类型\"\n\n"
            "**自动训练 DDL：**\n"
            "\"从 StarRocks 自动训练 DDL\"\n\n"
            "**批量训练：**\n"
            "请使用 API：`POST /api/lineage/training/glossary`"
        )


def _parse_glossary_input(text: str) -> tuple[str, str, str]:
    """
    Try to parse glossary term from natural language input.
    Returns (term, table, description) or ("", "", "").
    """
    import re

    # Pattern: "术语/词" ... "表/对应" table_name
    patterns = [
        r"(?:术语|词)[：:]\s*(\S+)\s+(?:对应|→|->|表)\s*(\S+)",
        r"(?:添加|训练)\s*(\S+)\s+(?:对应|→|->|表)\s*(\S+)",
    ]

    for pat in patterns:
        m = re.search(pat, text)
        if m:
            term = m.group(1).strip("：:\"'")
            table = m.group(2).strip("：:\"'，。")
            # Extract remaining text as description
            desc = text[m.end():].strip().lstrip("，,。.").strip()
            return term, table, desc

    return "", "", ""
