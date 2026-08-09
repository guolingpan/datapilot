from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field


class ExpertTodo(BaseModel):
    id: str
    description: str
    status: Literal["pending", "running", "completed", "skipped", "failed"] = "pending"
    tool: str | None = None
    reason: str | None = None


class ExpertPlan(BaseModel):
    goal: str
    metric_key: str | None = None
    todos: list[ExpertTodo] = Field(default_factory=list)
    revision: int = 0


class DrillDownTarget(BaseModel):
    dimension: str
    value: str
    filters: dict[str, str | int | float] = Field(default_factory=dict)
    change: float
    contribution: float


class ContributionResult(BaseModel):
    dimension: str
    dimension_value: str
    current: float
    baseline: float
    change: float
    contribution: float


class DimensionBreakdown(BaseModel):
    dimension: str
    filters: dict[str, str | int | float] = Field(default_factory=dict)
    rows: list[ContributionResult] = Field(default_factory=list)
    selected_target: DrillDownTarget | None = None


class Evidence(BaseModel):
    id: str
    kind: Literal["metric", "freshness", "comparison", "breakdown", "lineage", "limitation"]
    statement: str
    source: str
    data: dict[str, Any] = Field(default_factory=dict)
    verified: bool = True


class ToolTrace(BaseModel):
    step: int
    tool: str
    status: Literal["success", "failed", "rejected", "skipped"]
    input_summary: dict[str, Any] = Field(default_factory=dict)
    output_summary: str = ""
    latency_ms: float = 0


class ExpertInsight(BaseModel):
    summary: str
    confidence: Literal["high", "medium", "low"]
    evidence: list[Evidence] = Field(default_factory=list)
    key_drivers: list[DrillDownTarget] = Field(default_factory=list)
    anomalies: list[str] = Field(default_factory=list)
    suggestions: list[str] = Field(default_factory=list)
    unresolved_questions: list[str] = Field(default_factory=list)


class ExpertResult(BaseModel):
    question: str
    status: Literal["completed", "partial", "failed", "guard_exhausted"]
    plan: ExpertPlan
    insight: ExpertInsight
    breakdowns: list[DimensionBreakdown] = Field(default_factory=list)
    tool_trace: list[ToolTrace] = Field(default_factory=list)
    steps_used: int = 0
    tool_calls_used: int = 0
    elapsed_ms: float = 0
    replan_count: int = 0
