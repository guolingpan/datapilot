from __future__ import annotations

import json
from pathlib import Path

from .evidence_ranker import rank_record
from .schemas import MetricContext


DEFAULT_PATH = Path(__file__).resolve().parent.parent / "data" / "metrics" / "metrics.json"


class MetricRepository:
    def __init__(self, path: Path = DEFAULT_PATH) -> None:
        self.path = path

    def all(self, include_inactive: bool = False) -> list[MetricContext]:
        try:
            raw = json.loads(self.path.read_text(encoding="utf-8"))
            metrics = [MetricContext.model_validate(item) for item in raw]
        except (OSError, ValueError):
            return []
        if include_inactive:
            return metrics
        return [item for item in metrics if item.lifecycle_status == "published"]

    def search(self, question: str, limit: int = 6) -> list[MetricContext]:
        query = question.lower()
        scored = []
        for metric in self.all():
            terms = [metric.metric_key, metric.display_name, *metric.measure_columns]
            score = sum(3 if term.lower() in query else 0 for term in terms)
            score += sum(1 for char in set(metric.display_name) if char in query)
            if score:
                scored.append((score, rank_record(metric), metric))
        return [row[2] for row in sorted(scored, key=lambda row: (row[0], row[1]), reverse=True)[:limit]]

    def for_table(self, table_name: str) -> list[MetricContext]:
        normalized = table_name.lower()
        return [metric for metric in self.all() if metric.source_table.lower() == normalized]
