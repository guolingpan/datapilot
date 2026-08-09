from __future__ import annotations

import json
from pathlib import Path

from .evidence_ranker import rank_record
from .schemas import GlossaryContext


DEFAULT_PATH = Path(__file__).resolve().parent.parent / "data" / "glossary" / "terms.json"


class GlossaryRepository:
    def __init__(self, path: Path = DEFAULT_PATH) -> None:
        self.path = path

    def all(self) -> list[GlossaryContext]:
        try:
            raw = json.loads(self.path.read_text(encoding="utf-8"))
            return [GlossaryContext.model_validate(item) for item in raw]
        except (OSError, ValueError):
            return []

    def search(self, question: str, limit: int = 8) -> list[GlossaryContext]:
        query = question.lower()
        matches = [item for item in self.all() if any(
            value.lower() in query for value in [item.name, item.key, *item.aliases]
        ) and item.lifecycle_status not in ("deprecated", "retired")]
        return sorted(matches, key=rank_record, reverse=True)[:limit]
