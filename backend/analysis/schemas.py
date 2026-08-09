from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field


class AnalysisStep(BaseModel):
    order: int
    operation: Literal["total_comparison", "dimension_breakdown", "contribution", "summary"]
    dimension: str | None = None
    description: str
    executable: bool = False
    sql: str | None = None


class AnalysisPlan(BaseModel):
    question: str
    metric_key: str | None = None
    metric_display_name: str | None = None
    source_table: str | None = None
    metric_formula: str | None = None
    baseline: str
    execution_strategy: Literal["independent_dimension_breakdown"] = "independent_dimension_breakdown"
    steps: list[AnalysisStep]
    warnings: list[str] = Field(default_factory=list)


class ContributionEvidence(BaseModel):
    dimension: str
    dimension_value: str
    current: float
    baseline: float
    change: float
    contribution: float


class Insight(BaseModel):
    kind: Literal["fact", "driver", "limitation"]
    title: str
    description: str
    dimension: str | None = None
    dimension_value: str | None = None
    change: float | None = None
    contribution: float | None = None
    evidence_step: int | None = None


class AnalysisResult(BaseModel):
    plan: AnalysisPlan
    status: Literal["completed", "partial", "not_executed", "failed"]
    insights: list[Insight] = Field(default_factory=list)
    evidence: list[ContributionEvidence] = Field(default_factory=list)
    limitations: list[str] = Field(default_factory=list)
    executed_steps: list[int] = Field(default_factory=list)
    failed_steps: list[int] = Field(default_factory=list)
    metadata: dict[str, Any] = Field(default_factory=dict)
