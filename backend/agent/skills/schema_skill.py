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

from backend.agent.base_skill import BaseSkill
from backend.agent.prompts import TABLE_EXTRACTION_PROMPT
from backend.models.sse_event import SSEEventType, SummaryData, make_sse_message
from backend.services.metadata_service import get_ddl, get_metric_report, list_tables, parse_columns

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

        # Layer catalog questions are not table-detail questions. Resolve this
        # before table extraction so an LLM cannot mistake "dwm" for a table.
        is_catalog_question = any(word in question for word in ("有哪些表", "表列表", "所有表"))
        table_names = [] if is_catalog_question else await self._extract_table_names(question)

        metadata_parts: List[str] = []

        if table_names:
            # Local snapshot is the primary source. StarRocks is only a
            # cache-miss fallback for newly-created tables.
            for table in table_names:
                ddl = get_ddl(table)
                try:
                    if not ddl:
                        ddl = await self._starrocks.get_create_table_ddl(table)
                    if ddl:
                        metadata_parts.append(
                            _render_table_metadata(table, ddl, question, get_metric_report(table))
                        )
                    else:
                        metadata_parts.append(f"### 表 {table}\n未找到该表。")
                except Exception as exc:
                    metadata_parts.append(f"### 表 {table}\n查询失败: {exc}")
        else:
            # Listing from the local snapshot avoids N+1 metadata requests.
            layer_filter = _extract_layer_keyword(question)
            tables = list_tables(layer_filter)
            metadata_parts.append(_render_table_catalog(tables, question))

        if not metadata_parts:
            yield make_sse_message(
                SSEEventType.SUMMARY,
                SummaryData(text="未查询到相关表信息，请检查数仓连接配置或表名拼写。"),
            )
            return

        yield make_sse_message(
            SSEEventType.SUMMARY,
            SummaryData(text="\n\n".join(metadata_parts)),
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


def _render_table_metadata(
    table: str, ddl: str, question: str, report: str | None = None
) -> str:
    if _is_design_question(question):
        return _render_design_analysis(table, ddl, report)
    if re.search(r"\bddl\b|建表语句|建表SQL", question, re.IGNORECASE):
        return f"### `{table}` 的 DDL\n\n```sql\n{ddl}\n```"
    columns = parse_columns(ddl)
    if not columns:
        return f"### `{table}` 的 DDL\n\n```sql\n{ddl}\n```"
    rows = ["| 字段 | 类型 | 注释 |", "|---|---|---|"]
    rows.extend(
        f"| `{col['name']}` | `{col['type']}` | {col['comment'] or '-'} |"
        for col in columns
    )
    return f"### `{table}` 表结构（{len(columns)} 个字段）\n\n" + "\n".join(rows)


def _render_table_catalog(tables: list[str], question: str) -> str:
    visible = tables[:100]
    if "主题域" not in question and "业务域" not in question:
        table_list = "\n".join(f"- `{table}`" for table in visible)
        suffix = "\n\n> 仅展示前 100 张。" if len(tables) > 100 else ""
        return f"### 表列表（共 {len(tables)} 张）\n\n{table_list}{suffix}"

    rows = ["| 表名 | 主题域 | 业务定位 |", "|---|---|---|"]
    theme_counts: dict[str, int] = {}
    for table in visible:
        report = get_metric_report(table)
        definition = _extract_report_definition(report) or "暂无已存业务定义"
        theme = _infer_theme(table, definition)
        theme_counts[theme] = theme_counts.get(theme, 0) + 1
        rows.append(f"| `{table}` | {theme} | {definition} |")
    summary = "、".join(f"**{theme}** {count} 张" for theme, count in theme_counts.items())
    suffix = "\n\n> 仅展示前 100 张。" if len(tables) > 100 else ""
    return (
        f"### 表列表与主题域（共 {len(tables)} 张）\n\n"
        f"主题分布：{summary}。\n\n" + "\n".join(rows) + suffix
    )


def _extract_report_definition(report: str | None) -> str:
    if not report:
        return ""
    match = re.search(r"\*\*定义\*\*[：:]\s*([^\n]+)", report)
    return match.group(1).strip().rstrip("。") if match else ""


def _infer_theme(table: str, definition: str) -> str:
    text = f"{table} {definition}".lower()
    rules = [
        ("搜索行为域", ("search", "搜索")),
        ("内容消费域", ("watch", "reel", "playback", "播放", "观看", "短剧", "短视频")),
        ("广告投放域", ("ad_", "advert", "campaign", "广告", "投放")),
        ("交易支付域", ("trade", "order", "pay", "subscribe", "订单", "支付", "订阅")),
        ("用户增长域", ("user_create", "register", "retention", "新增", "注册", "留存")),
    ]
    for theme, keywords in rules:
        if any(keyword in text for keyword in keywords):
            return theme
    return "其他业务域"


def _is_design_question(question: str) -> bool:
    return any(word in question.lower() for word in (
        "设计思路", "字段设计", "为什么这样设计", "业务含义", "业务意义",
        "业务定位", "指标体系", "核心定位", "用途", "做什么的", "怎么设计",
    ))


def _render_design_analysis(table: str, ddl: str, report: str | None) -> str:
    columns = parse_columns(ddl)
    column_names = {col["name"] for col in columns}
    pk = _extract_ddl_list(ddl, r"PRIMARY\s+KEY\s*\(([^)]+)\)")
    partition = _extract_ddl_text(ddl, r"PARTITION\s+BY\s+([^\n]+)")
    distribution = _extract_ddl_text(ddl, r"DISTRIBUTED\s+BY\s+([^\n]+)")

    business = _extract_report_business(report)
    sources = _extract_report_section(report, "来源表作用", max_items=9)
    filters = _extract_report_section(report, "过滤条件含义", max_items=7)
    grain = " × ".join(f"`{name}`" for name in pk) if pk else "以建表主键定义"

    groups = [
        ("投放成本与流量", ("spend", "spend_net", "impressions", "gross_impressions", "clicks", "pv", "button_clicks")),
        ("用户获取与活跃", ("new_user_count", "active_user_count", "dau", "new_unt")),
        ("收入与变现", ("all_income", "all_pay", "all_order", "all_subscription", "all_ad_income", "pay_net_amt")),
        ("新用户变现", ("new_user_income", "new_user_pay", "new_user_order", "new_user_subscription", "new_ad_income")),
        ("修正与净收入", ("all_income_fix", "all_ad_income_fix", "new_user_income_fix", "new_ad_income_fix", "all_subscription_net")),
        ("去重用户集合", ("pay_unt", "order_unt", "sub_unt", "ad_unt", "refund_unt")),
    ]
    metric_sections = []
    for label, candidates in groups:
        present = [name for name in candidates if name in column_names]
        if present:
            metric_sections.append(f"- **{label}**：" + "、".join(f"`{name}`" for name in present))

    model_lines = ["- 使用 **Primary Key 模型**，适合按业务主键持续更新日报结果。"]
    if partition:
        model_lines.append(f"- 按 `{partition}` 分区，时间范围查询可以进行分区裁剪。")
    if distribution:
        model_lines.append(f"- 使用 `{distribution}` 分布数据，支持集群并行计算。")
    bitmap_cols = [col["name"] for col in columns if col["type"].lower() == "bitmap"]
    if bitmap_cols:
        model_lines.append(
            "- 使用 Bitmap 保存去重用户集合（如 "
            + "、".join(f"`{name}`" for name in bitmap_cols[:6])
            + "），便于快速计算不同维度组合下的用户数。"
        )

    return (
        f"## `{table}` 的设计思路\n\n"
        f"{business}\n\n"
        "### 1. 数据粒度\n\n"
        f"该表的主键粒度是 {grain}。每一行代表这一组维度下的日汇总结果，"
        "适合广告投放 ROI、获客和商业化分析。\n\n"
        "### 2. 指标体系\n\n"
        + "\n".join(metric_sections)
        + "\n\n### 3. StarRocks 物理设计\n\n"
        + "\n".join(model_lines)
        + ("\n\n### 4. 数据来源与加工口径\n\n" + sources if sources else "")
        + ("\n\n**关键过滤口径：**\n\n" + filters if filters else "")
        + "\n\n### 5. 数据质量设计\n\n"
        "- `_fix` 字段保留修正后的收入口径，用于处理广告收益校正或归因调整。\n"
        "- `_net` 字段保留净额口径，便于分析扣除退款、平台分成或其他调整后的实际价值。\n"
        "- `all_` 与 `new_user_` 两套指标并存，可以直接比较整体表现与新客 ROI。\n\n"
        + "### 6. 总结\n\n"
        "这不是单纯的字段宽表，而是围绕投放成本、用户获取、活跃和收入变现构建的 ADS 层日汇总模型。"
        "查询侧可以直接按日期、国家、广告活动和平台切分指标，避免临时关联多张明细表。"
    )


def _extract_report_business(report: str | None) -> str:
    if not report:
        return "### 核心定位\n\n该表位于 ADS 应用层，用于承载面向业务分析的汇总指标。"
    match = re.search(r"## 业务说明\s*(.*?)(?=\n### 指标含义|\n---|\Z)", report, re.DOTALL)
    text = match.group(1).strip() if match else ""
    return "### 核心定位\n\n" + (text or "该表用于承载面向业务分析的汇总指标。")


def _extract_report_section(report: str | None, heading: str, max_items: int) -> str:
    if not report:
        return ""
    match = re.search(
        rf"### {re.escape(heading)}\s*(.*?)(?=\n### |\n---|\Z)", report, re.DOTALL
    )
    if not match:
        return ""
    bullets = [line for line in match.group(1).strip().splitlines() if line.strip().startswith("-")]
    return "\n".join(bullets[:max_items])


def _extract_ddl_list(ddl: str, pattern: str) -> list[str]:
    match = re.search(pattern, ddl, re.IGNORECASE)
    if not match:
        return []
    return [part.strip().strip("`") for part in match.group(1).split(",")]


def _extract_ddl_text(ddl: str, pattern: str) -> str:
    match = re.search(pattern, ddl, re.IGNORECASE)
    return match.group(1).strip() if match else ""
