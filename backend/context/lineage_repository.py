from __future__ import annotations

import json
from pathlib import Path

from .schemas import EvidenceRef, ImpactAnalysis, LineageContext


DEFAULT_PATH = Path(__file__).resolve().parent.parent / "data" / "warehouse_snapshot" / "lineage_edges.json"


class LineageRepository:
    def __init__(self, path: Path = DEFAULT_PATH) -> None:
        self.path = path

    def _all(self) -> list[LineageContext]:
        try:
            rows = json.loads(self.path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            return []
        return [LineageContext(
            source_table=row["source_table"].lower(),
            target_table=row["target_table"].lower(),
            evidence=EvidenceRef(
                source=row["source"]["path"],
                source_hash=row["source"].get("sha256"),
                evidence_level=row.get("evidence_level", "verified"),
                runtime_verified=row["source"].get("runtime_verified", False),
            ),
        ) for row in rows]

    def get_upstream(self, table: str, limit: int = 40) -> list[LineageContext]:
        target = table.lower()
        return [edge for edge in self._all() if edge.target_table == target][:limit]

    def get_downstream(self, table: str, limit: int = 40) -> list[LineageContext]:
        source = table.lower()
        return [edge for edge in self._all() if edge.source_table == source][:limit]
