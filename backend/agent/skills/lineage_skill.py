"""
Lineage Skill — Find the SQL that builds the target table, analyze it,
and emit a structured text summary + G6 graph event.

SSE event flow:
  thinking(×N) → lineage_config → summary → done
"""
from __future__ import annotations

import logging
from typing import Any, AsyncGenerator, Dict, List, Optional, Tuple

from backend.agent.base_skill import BaseSkill, LLMError
from backend.agent.prompts import TABLE_EXTRACTION_PROMPT
from backend.config import get_settings
from backend.models.sse_event import (
    LineageConfigData,
    SSEEventType,
    SummaryData,
    make_sse_message,
)
from backend.services.lineage_service import (
    extract_lineage_from_directory_cached,
    lineage_events_to_g6,
)

logger = logging.getLogger(__name__)

_SQL_DISPLAY_LIMIT = 3000   # 展示给用户的 SQL 最大字符数
_SQL_ANALYSIS_LIMIT = 6000  # 喂给 LLM 分析的 SQL 最大字符数


class LineageSkill(BaseSkill):
    intent = "lineage"

    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:

        # ── 1. 提取目标表名 ──────────────────────────────────────────────────
        yield self._thinking("正在识别目标表...")
        table_names = await self._extract_table_names(question)

        if not table_names:
            yield make_sse_message(
                SSEEventType.SUMMARY,
                SummaryData(text=(
                    "未识别到具体表名，请指定要分析的表。\n\n"
                    "**示例：**\n"
                    "- `ads_order_daily 的上游血缘是什么？`\n"
                    "- `dwm.dwm_trade_user_order_1d 从哪来的？`"
                )),
            )
            return

        target = table_names[0]
        yield self._thinking(f"正在扫描 `{target}` 的建表脚本...")

        # ── 2. 扫描血缘目录，找到生成目标表的 SQL 文件 ───────────────────────
        from backend.models.lineage import WarehouseType

        settings = get_settings()
        matched: List[Tuple[str, str, list, list]] = []  # (file_path, raw_sql, inputs, outputs)
        all_events = []

        for scan_dir, wh in [
            (settings.bigdata_realtime_dir, WarehouseType.REALTIME),
            (settings.bigdata_batch_dir, WarehouseType.BATCH),
        ]:
            try:
                batch = extract_lineage_from_directory_cached(
                    scan_dir, enable_column_lineage=False
                )
                for file_result in batch.results:
                    for ev in file_result.events:
                        out_names = [ds.name.lower() for ds in ev.outputs]
                        is_match = any(
                            target.lower() == n.split(".")[-1] or target.lower() == n.lower()
                            for n in out_names
                        )
                        if is_match:
                            matched.append((
                                file_result.file_path,
                                file_result.raw_sql or "",
                                ev.inputs,
                                ev.outputs,
                            ))
                            all_events.append(ev)
                        else:
                            # 宽泛匹配：表名末尾包含
                            involved = {ds.name for ds in ev.outputs + ev.inputs}
                            if any(
                                target.lower() in n.lower() or n.lower().endswith(target.lower())
                                for n in involved
                            ):
                                all_events.append(ev)
            except Exception as exc:
                logger.warning("Lineage scan failed for %s: %s", scan_dir, exc)

        # ── 3. 推送血缘图谱事件（更新右侧面板）────────────────────────────────
        if all_events:
            g6 = lineage_events_to_g6(all_events, include_columns=False)
            yield make_sse_message(
                SSEEventType.LINEAGE,
                LineageConfigData(
                    nodes=[n.model_dump() for n in g6.nodes],
                    edges=[e.model_dump() for e in g6.edges],
                    target_table=target,
                ),
            )

        # ── 4. 无精确匹配：给出说明 ───────────────────────────────────────────
        if not matched:
            graph_hint = (
                f"\n\n> 已在右侧面板展示与 `{target}` 相关的节点（共 {len(all_events)} 条关联记录），"
                "也可点击顶部导航 **「血缘图谱」** 标签进行交互式搜索。"
                if all_events else
                "\n\n> 未在血缘脚本库中找到该表。可能该表由外部系统写入，或脚本目录未配置。"
                "请点击顶部导航 **「血缘图谱」** 标签，通过图谱界面手动搜索。"
            )
            yield make_sse_message(
                SSEEventType.SUMMARY,
                SummaryData(text=(
                    f"未找到生成 `{target}` 的 SQL 脚本（仅扫描到名称部分匹配的关联节点）。"
                    + graph_hint
                )),
            )
            return

        # ── 5. 有精确匹配：打印 SQL + LLM 逐块分析 ───────────────────────────
        file_path, raw_sql, inputs, outputs = matched[0]
        input_tables = [ds.name for ds in inputs]
        output_tables = [ds.name for ds in outputs]

        yield self._thinking(f"找到脚本 `{file_path}`，正在逐块分析...")

        # SQL 分析 prompt
        sql_for_analysis = raw_sql[:_SQL_ANALYSIS_LIMIT] if raw_sql else ""
        analysis_prompt = f"""你是数仓血缘分析专家。以下是生成表 `{target}` 的 SQL 脚本：

```sql
{sql_for_analysis}
```

请按以下结构分析（用中文，Markdown 格式）：

### 直接上游表
列出所有 FROM / JOIN 引用的表（每行一个，格式：`表名` — 作用说明）。

### 逐块逻辑解析
按 SQL 的主要子句（CTE / INSERT INTO / SELECT / JOIN / WHERE / GROUP BY 等）逐块一句话描述其作用。

### 上游链路总结
用 1-2 句话总结：数据从哪里来，经过什么加工，最终写入 `{target}`。"""

        try:
            analysis = await self._call_llm(
                [{"role": "user", "content": analysis_prompt}],
                temperature=0.2,
            )
        except LLMError as exc:
            analysis = f"（LLM 分析失败：{exc}）"

        # ── 6. 组装最终 summary 输出 ──────────────────────────────────────────
        sql_display = raw_sql[:_SQL_DISPLAY_LIMIT] if raw_sql else ""
        truncate_note = f"\n\n*（SQL 过长，仅展示前 {_SQL_DISPLAY_LIMIT} 字符）*" if raw_sql and len(raw_sql) > _SQL_DISPLAY_LIMIT else ""

        graph_link = (
            "\n\n---\n\n"
            "> 🔗 交互式血缘图谱已同步至右侧面板，"
            "点击顶部导航 **「血缘图谱」** 标签可查看完整节点关系图并展开上游链路。"
        )

        response = f"""## `{target}` 血缘分析

**来源脚本：** `{file_path}`
**直接输出表：** {" / ".join(f"`{t}`" for t in output_tables)}
**直接输入表（{len(input_tables)} 张）：** {" / ".join(f"`{t}`" for t in input_tables) if input_tables else "未识别到"}

---

### 建表 SQL

```sql
{sql_display}
```{truncate_note}

---

{analysis}
{graph_link}"""

        yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text=response))

    async def _extract_table_names(self, user_message: str) -> List[str]:
        import re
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
