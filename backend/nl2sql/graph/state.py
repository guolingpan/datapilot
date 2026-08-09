from __future__ import annotations

from typing import Any, Literal, TypedDict

from backend.context.schemas import DataContext
from backend.nl2sql.schemas import SQLValidationResult


WorkflowStatus = Literal[
    "RUNNING",
    "RETRYABLE_ERROR",
    "NON_RETRYABLE_ERROR",
    "SAFETY_REJECTED",
    "EXECUTION_FAILED",
    "SUCCESS",
]


class TraceStep(TypedDict, total=False):
    node: str
    status: str
    detail: str
    latency_ms: float
    retry_count: int


class NL2SQLState(TypedDict, total=False):
    question: str
    session_id: str
    user_id: str | None
    messages: list[dict[str, str]]
    context: DataContext
    generated_sql: str
    validated_sql: str
    validation_result: SQLValidationResult
    explain_result: dict[str, Any]
    execution_result: dict[str, Any]
    summary: str
    error: str
    error_codes: list[str]
    status: WorkflowStatus
    retry_count: int
    max_retries: int
    enable_explain: bool
    enable_execution: bool
    max_rows: int
    trace: list[TraceStep]
    latency: dict[str, float]
    started_at: float
    total_latency_ms: float
    generator: str
    rejected: bool
