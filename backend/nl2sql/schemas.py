from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field

from backend.context.schemas import DataContext


class ValidationIssue(BaseModel):
    level: Literal["error", "warning"]
    code: str
    message: str


class SQLValidationResult(BaseModel):
    valid: bool
    level: Literal["L0", "L1", "L2"]
    tables: list[str] = Field(default_factory=list)
    issues: list[ValidationIssue] = Field(default_factory=list)


class SQLCandidate(BaseModel):
    question: str
    sql: str
    generator: str
    context: DataContext
    validation: SQLValidationResult
    attempts: int = 1
    rejected: bool = False
    rejection_reason: str | None = None
