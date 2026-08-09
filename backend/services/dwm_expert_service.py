"""Evidence collection and deterministic analysis for the DWM expert."""
from __future__ import annotations

import re
from dataclasses import dataclass, field
from typing import Any

from backend.context.lineage_repository import LineageRepository
from backend.context.metadata_repository import MetadataRepository
from backend.services.metadata_service import get_metric_report


@dataclass
class DwmTableEvidence:
    table: str
    theme: str
    definition: str = ""
    grain: list[str] = field(default_factory=list)
    dimensions: list[dict[str, str]] = field(default_factory=list)
    metrics: list[dict[str, str]] = field(default_factory=list)
    partition: str = ""
    upstream: list[str] = field(default_factory=list)
    sources: list[str] = field(default_factory=list)
    missing: list[str] = field(default_factory=list)

    @property
    def coverage(self) -> int:
        checks = (self.definition, self.grain, self.dimensions, self.metrics, self.upstream)
        return round(sum(bool(value) for value in checks) / len(checks) * 100)


class DwmExpertService:
    def __init__(self) -> None:
        self.metadata = MetadataRepository()
        self.lineage = LineageRepository()

    async def catalog(self) -> list[DwmTableEvidence]:
        return [await self.collect(table.table_name, include_lineage=False)
                for table in self.metadata.list("dwm")]

    async def collect(self, table: str, *, include_lineage: bool = True) -> DwmTableEvidence:
        normalized = _normalize_table(table)
        table_context = self.metadata.get(normalized)
        report = get_metric_report(normalized) or ""
        columns = [{
            "name": column["column_name"],
            "type": column["data_type"],
            "comment": column["description"],
        } for column in table_context.columns] if table_context else []
        definition = _report_definition(report)
        evidence = DwmTableEvidence(
            table=normalized,
            theme=table_context.business_domain if table_context else infer_dwm_theme(normalized, definition),
            definition=definition,
            grain=table_context.grain if table_context else [],
            partition=table_context.partition_column or "" if table_context else "",
            sources=_report_sources(report) or ([ref.source for ref in table_context.evidence] if table_context else []),
        )
        evidence.dimensions, evidence.metrics = classify_columns(columns, evidence.grain)
        if include_lineage:
            evidence.upstream = await _stored_direct_upstream(normalized)
            if not evidence.upstream:
                evidence.upstream = sorted({edge.source_table for edge in self.lineage.get_upstream(normalized)})
        if not table_context:
            evidence.missing.append("DDL")
        if not report:
            evidence.missing.append("指标/业务报告")
        if include_lineage and not evidence.upstream:
            evidence.missing.append("持久化直接上游")
        return evidence


def classify_columns(
    columns: list[dict[str, str]], grain: list[str]
) -> tuple[list[dict[str, str]], list[dict[str, str]]]:
    grain_set = {name.lower() for name in grain}
    metric_tokens = (
        "count", "cnt", "num", "amount", "amt", "income", "revenue", "cost",
        "spend", "pay", "order", "click", "pv", "uv", "dau", "duration", "rate",
    )
    dimensions: list[dict[str, str]] = []
    metrics: list[dict[str, str]] = []
    for column in columns:
        name = column["name"].lower()
        col_type = column["type"].lower()
        comment = column.get("comment", "")
        is_metric = (
            name not in grain_set
            and (any(token in name for token in metric_tokens)
                 or col_type.startswith(("decimal", "double", "float"))
                 or col_type == "bitmap")
        )
        (metrics if is_metric else dimensions).append({
            "name": column["name"], "type": column["type"], "comment": comment,
        })
    return dimensions, metrics


def infer_dwm_theme(table: str, definition: str = "") -> str:
    text = f"{table} {definition}".lower()
    rules = (
        ("搜索行为域", ("search", "搜索")),
        ("内容消费域", ("watch", "reel", "playback", "播放", "观看", "内容")),
        ("广告投放域", ("advert", "campaign", "ad_", "广告", "投放")),
        ("交易支付域", ("trade", "order", "pay", "subscribe", "订单", "支付", "订阅")),
        ("用户增长域", ("user_create", "register", "retention", "新增", "注册", "留存")),
    )
    for theme, keywords in rules:
        if any(keyword in text for keyword in keywords):
            return theme
    return "待治理主题域"


def _normalize_table(table: str) -> str:
    value = table.strip().strip("`").lower()
    return value if "." in value else f"dwm.{value}"


def _report_definition(report: str) -> str:
    match = re.search(r"\*\*定义\*\*[：:]\s*([^\n]+)", report)
    if match:
        return match.group(1).strip().rstrip("。")
    match = re.search(r"## 业务说明\s*(.*?)(?=\n### |\n---|\Z)", report, re.DOTALL)
    return re.sub(r"\s+", " ", match.group(1)).strip()[:240] if match else ""


def _report_sources(report: str) -> list[str]:
    section = re.search(r"### 来源表作用\s*(.*?)(?=\n### |\n---|\Z)", report, re.DOTALL)
    if not section:
        return []
    return re.findall(r"`([a-zA-Z0-9_]+\.[a-zA-Z0-9_]+)`", section.group(1))


def _ddl_list(ddl: str, pattern: str) -> list[str]:
    match = re.search(pattern, ddl, re.IGNORECASE)
    return [item.strip().strip("`") for item in match.group(1).split(",")] if match else []


def _ddl_text(ddl: str, pattern: str) -> str:
    match = re.search(pattern, ddl, re.IGNORECASE)
    return match.group(1).strip() if match else ""


async def _stored_direct_upstream(table: str) -> list[str]:
    try:
        from backend.db.lineage_store import get_lineage_store

        store = get_lineage_store()
        candidates = await store.search_nodes(table, limit=20)
        short = table.split(".")[-1]
        center = next((node for node in candidates if node.get("name", "").lower() in (table, short)
                       or node.get("name", "").lower().split(".")[-1] == short), None)
        if not center:
            return []
        nodes, edges = await store.get_upstream_lineage(center["id"], depth=1)
        node_names = {node["id"]: node.get("name", node["id"]) for node in nodes}
        return sorted({node_names[edge["source_id"]] for edge in edges
                       if edge.get("target_id") == center["id"] and edge.get("source_id") in node_names})
    except Exception:
        return []
