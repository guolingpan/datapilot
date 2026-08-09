from __future__ import annotations

import json
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Iterable


DEFAULT_DATASET = Path(__file__).resolve().parent / "datasets" / "nl2sql_cases.json"


@dataclass(frozen=True)
class EvaluationCase:
    id: str
    question: str
    expected_tables: tuple[str, ...] = ()
    expected_metrics: tuple[str, ...] = ()
    expected_filters: dict[str, Any] = field(default_factory=dict)
    expected_dimensions: tuple[str, ...] = ()
    required_relationships: tuple[dict[str, Any], ...] = ()
    reference_sql: str | None = None
    notes: str = ""
    expected_rejection: bool = False
    online_enabled: bool = True

    @classmethod
    def from_dict(cls, value: dict[str, Any]) -> "EvaluationCase":
        return cls(
            id=str(value["id"]),
            question=str(value["question"]),
            expected_tables=tuple(value.get("expected_tables", ())),
            expected_metrics=tuple(value.get("expected_metrics", ())),
            expected_filters=dict(value.get("expected_filters", {})),
            expected_dimensions=tuple(value.get("expected_dimensions", ())),
            required_relationships=tuple(value.get("required_relationships", ())),
            reference_sql=value.get("reference_sql"),
            notes=str(value.get("notes", "")),
            expected_rejection=bool(value.get("expected_rejection", False)),
            online_enabled=bool(value.get("online_enabled", True)),
        )


class EvaluationDataset:
    """Immutable case collection. Loading is independent from evaluation execution."""

    def __init__(self, cases: Iterable[EvaluationCase]) -> None:
        self.cases = tuple(cases)

    @classmethod
    def load(cls, path: Path | str = DEFAULT_DATASET) -> "EvaluationDataset":
        values = json.loads(Path(path).read_text(encoding="utf-8"))
        return cls(EvaluationCase.from_dict(value) for value in values)
