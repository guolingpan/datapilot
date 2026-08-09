from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field


class AnalysisStep(BaseModel):
    order: int
    operation: Literal["baseline", "trend", "drilldown", "contribution", "diagnostic", "summary"]
    dimension: str | None = None
    description: str


class AnalysisPlan(BaseModel):
    question: str
    metric_key: str | None = None
    baseline: str
    steps: list[AnalysisStep]
    warnings: list[str] = Field(default_factory=list)


class AnalysisReport(BaseModel):
    facts: list[str] = Field(default_factory=list)
    findings: list[str] = Field(default_factory=list)
    hypotheses: list[str] = Field(default_factory=list)
    recommendations: list[str] = Field(default_factory=list)
    limitations: list[str] = Field(default_factory=list)
    evidence: list[dict[str, Any]] = Field(default_factory=list)
