"""Value objects shared by the dataware ingestion pipeline."""
from __future__ import annotations

from dataclasses import asdict, dataclass, field
from typing import Any


@dataclass(frozen=True)
class SourceRef:
    path: str
    source_type: str
    sha256: str
    repository: str
    runtime_verified: bool = False

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)


@dataclass
class AssetRecord:
    asset_id: str
    asset_type: str
    name: str
    source: SourceRef
    attributes: dict[str, Any] = field(default_factory=dict)

    def to_dict(self) -> dict[str, Any]:
        result = asdict(self)
        result["source"] = self.source.to_dict()
        return result


@dataclass(frozen=True)
class LineageEdgeRecord:
    source_table: str
    target_table: str
    source: SourceRef
    evidence_level: str = "verified"

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)
