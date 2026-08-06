"""Dedicated, evidence-first DWM expert skill."""
from __future__ import annotations

import re
from collections import Counter
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill
from backend.models.sse_event import SSEEventType, SummaryData, make_sse_message
from backend.services.dwm_expert_service import DwmExpertService, DwmTableEvidence


class DwmExpertSkill(BaseSkill):
    intent = "dwm_expert"

    async def handle(
        self, question: str, context: List[Dict[str, str]], session_id: str = "", **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        yield self._thinking("DWM 专家正在采集本地元数据、指标报告与持久化血缘证据...")
        service = DwmExpertService()
        tables = _extract_dwm_tables(question)
        question_type = classify_dwm_question(question, bool(tables))
        if tables:
            evidence = await service.collect(tables[0])
            text = _render_table_evidence(evidence)
            if question_type == "sql_example":
                text += _render_sql_example(evidence)
        else:
            catalog = await service.catalog()
            if question_type == "sql_example" and catalog:
                evidence = await service.collect(catalog[0].table)
                text = _render_table_evidence(evidence) + _render_sql_example(evidence)
            else:
                text = _render_catalog(catalog)
        yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text=text))


def _extract_dwm_tables(question: str) -> list[str]:
    qualified = re.findall(r"\bdwm\.[a-z][a-z0-9_]*\b", question.lower())
    if qualified:
        return qualified
    return [f"dwm.{name}" for name in re.findall(r"\b(dwm_[a-z0-9_]+)\b", question.lower())]


def classify_dwm_question(question: str, has_table: bool = False) -> str:
    text = question.lower()
    if any(word in text for word in ("sql", "查询示例", "怎么查")):
        return "sql_example"
    if has_table:
        return "table_evidence"
    return "catalog"


def _render_catalog(items: list[DwmTableEvidence]) -> str:
    if not items:
        return "## DWM 专家结论\n\n本地元数据快照中没有找到 DWM 表。请先完成元数据同步。"
    counts = Counter(item.theme for item in items)
    rows = ["| 表名 | 主题域 | 业务定义证据 |", "|---|---|---|"]
    for item in items:
        definition = item.definition or "未收录；主题域仅按表名推断"
        rows.append(f"| `{item.table}` | {item.theme} | {definition} |")
    distribution = "、".join(f"{theme} {count} 张" for theme, count in counts.items())
    return (
        "## DWM 专家结论\n\n"
        f"本地快照共找到 **{len(items)}** 张 DWM 表，主题分布为：{distribution}。\n\n"
        + "\n".join(rows)
        + "\n\n### 证据说明\n\n"
          "- 表清单来自本地持久化 DDL 快照。\n"
          "- 业务定义优先来自已生成的指标/血缘报告。\n"
          "- 没有业务定义的主题域是命名规则推断，不标记为已验证事实。"
    )


def _render_table_evidence(item: DwmTableEvidence) -> str:
    grain = " × ".join(f"`{name}`" for name in item.grain) or "未从 DDL 识别"
    dimensions = _column_list(item.dimensions)
    metrics = _column_list(item.metrics)
    upstream = "\n".join(f"- `{name}`" for name in item.upstream) or "- 持久化图中未找到直接上游"
    missing = "、".join(item.missing) if item.missing else "无"
    return f"""## `{item.table}` DWM 专家分析

### 直接结论

- **主题域**：{item.theme}
- **业务定位**：{item.definition or '尚无已存业务定义，不能仅凭表名下结论'}
- **聚合粒度**：{grain}
- **分区策略**：{f'`{item.partition}`' if item.partition else '未从 DDL 识别'}

### 维度证据

{dimensions}

### 指标证据

{metrics}

### 直接上游

{upstream}

### 证据质量

- **覆盖率**：{item.coverage}%
- **缺失项**：{missing}
- 字段分类基于主键、类型和命名规则；没有字段注释时属于结构推断。
"""


def _column_list(columns: list[dict[str, str]]) -> str:
    if not columns:
        return "- 未识别"
    return "\n".join(
        f"- `{column['name']}` (`{column['type']}`)：{column['comment'] or '无字段注释'}"
        for column in columns[:40]
    )


def _render_sql_example(item: DwmTableEvidence) -> str:
    dimensions = [column["name"] for column in item.dimensions if column["name"] not in item.grain]
    group_by = (item.grain[:1] + dimensions[:1])[:2]
    metric = item.metrics[0]["name"] if item.metrics else ""
    if not group_by or not metric:
        return "\n\n### SQL 示例\n\n当前证据不足，无法生成有明确维度与指标口径的查询。"
    select_dims = ",\n    ".join(f"`{name}`" for name in group_by)
    group_dims = ", ".join(f"`{name}`" for name in group_by)
    sql = (
        f"SELECT\n    {select_dims},\n    SUM(`{metric}`) AS `{metric}`\n"
        f"FROM `{item.table}`\nGROUP BY {group_dims}\nLIMIT 100;"
    )
    return (
        "\n\n### 基于快照字段生成的 SQL 示例\n\n"
        f"```sql\n{sql}\n```\n\n"
        "> 已通过本地 DDL 做表名和字段存在性校验；当前未连接正式环境，因此未执行 EXPLAIN。"
    )
