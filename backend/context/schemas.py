from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field


EvidenceLevel = Literal["trusted", "verified", "generated", "inferred"]
LifecycleStatus = Literal["draft", "published", "deprecated", "retired"]


class EvidenceRef(BaseModel):
    source: str
    evidence_level: EvidenceLevel = "inferred"
    source_hash: str | None = None
    runtime_verified: bool = False


class TableContext(BaseModel):
    table_name: str
    display_name: str = ""
    warehouse_layer: str = "unknown"
    business_domain: str = "待治理主题域"
    description: str = ""
    grain: list[str] = Field(default_factory=list)
    partition_column: str | None = None
    owner: str = "admin"
    freshness: str = "⚠️ 待确认"
    deprecated: bool = False
    tags: list[str] = Field(default_factory=list)
    columns: list[dict[str, Any]] = Field(default_factory=list)
    evidence: list[EvidenceRef] = Field(default_factory=list)


class MetricContext(BaseModel):
    metric_key: str
    display_name: str
    definition: str
    formula: str
    source_table: str
    measure_columns: list[str]
    dimensions: list[str]
    time_grain: str
    timezone: str = "Asia/Shanghai"
    default_comparison: Literal["day_over_day"] = "day_over_day"
    freshness: str = "T+1 09:00"
    date_column: str = "dt"
    default_filters: list[str] = Field(default_factory=list)
    owner: str = "admin"
    evidence_level: EvidenceLevel
    lifecycle_status: LifecycleStatus
    version: str = "1.0"
    evidence: list[EvidenceRef] = Field(default_factory=list)


class GlossaryContext(BaseModel):
    key: str
    name: str
    definition: str
    aliases: list[str] = Field(default_factory=list)
    related_fields: list[str] = Field(default_factory=list)
    rules: list[str] = Field(default_factory=list)
    evidence_level: EvidenceLevel
    lifecycle_status: LifecycleStatus
    evidence: list[EvidenceRef] = Field(default_factory=list)


class LineageContext(BaseModel):
    source_table: str
    target_table: str
    evidence: EvidenceRef


class DataContextRequest(BaseModel):
    question: str
    purpose: str = "warehouse_qa"
    user_id: str | None = None
    max_tables: int = 8
    max_metrics: int = 6
    max_lineage_edges: int = 40


class DataContext(BaseModel):
    question: str
    purpose: str
    tables: list[TableContext] = Field(default_factory=list)
    metrics: list[MetricContext] = Field(default_factory=list)
    business_rules: list[str] = Field(default_factory=list)
    lineage: list[LineageContext] = Field(default_factory=list)
    sql_examples: list[dict[str, Any]] = Field(default_factory=list)
    glossary: list[GlossaryContext] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)


class ImpactAnalysis(BaseModel):
    subject: str
    upstream: list[LineageContext] = Field(default_factory=list)
    downstream: list[LineageContext] = Field(default_factory=list)
    impacted_metrics: list[MetricContext] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)
