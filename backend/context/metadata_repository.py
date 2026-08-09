from __future__ import annotations

import re
import json
from pathlib import Path

from backend.services.metadata_service import get_ddl, list_tables, parse_columns

from .schemas import EvidenceRef, TableContext


_THEMES = (
    ("搜索行为域", ("search",)),
    ("内容消费域", ("watch", "reel", "playback", "episode")),
    ("广告投放域", ("advert", "campaign", "_ad_", "ads_bs_")),
    ("交易支付域", ("trade", "order", "pay", "subscribe")),
    ("用户增长域", ("user_create", "register", "retention", "active")),
)


def infer_domain(table_name: str) -> str:
    value = table_name.lower()
    for theme, tokens in _THEMES:
        if any(token in value for token in tokens):
            return theme
    return "待治理主题域"


class MetadataRepository:
    snapshot_path = Path(__file__).resolve().parent.parent / "data" / "warehouse_snapshot" / "tables.json"

    def _snapshot_tables(self) -> set[str]:
        try:
            return {row["table_name"].lower() for row in json.loads(
                self.snapshot_path.read_text(encoding="utf-8")
            )}
        except (OSError, ValueError, KeyError, TypeError):
            return set()

    def list(self, layer: str = "") -> list[TableContext]:
        result = []
        names = set(list_tables(layer))
        prefix = f"{layer.lower()}." if layer else ""
        names.update(name for name in self._snapshot_tables() if not prefix or name.startswith(prefix))
        for name in sorted(names):
            table = self.get(name)
            if table:
                result.append(table)
        return result

    def get(self, table_name: str) -> TableContext | None:
        normalized = table_name.strip().strip("`").lower()
        ddl = get_ddl(normalized)
        if not ddl:
            if normalized not in self._snapshot_tables():
                return None
            layer = normalized.split(".", 1)[0] if "." in normalized else "unknown"
            return TableContext(
                table_name=normalized,
                warehouse_layer=layer,
                business_domain=infer_domain(normalized),
                description="⚠️ 仅在离线 SQL 资产中识别，尚无 DDL 字段快照",
                evidence=[EvidenceRef(
                    source="backend/data/warehouse_snapshot/tables.json",
                    evidence_level="verified", runtime_verified=False,
                )],
            )
        grain_match = re.search(r"PRIMARY\s+KEY\s*\(([^)]+)\)", ddl, re.I)
        grain = [item.strip().strip("`") for item in grain_match.group(1).split(",")] if grain_match else []
        partition_match = re.search(r"PARTITION\s+BY\s+([^\n]+)", ddl, re.I)
        partition = None
        if partition_match:
            column_match = re.search(r"\b(dt|date|event_date|create_date)\b", partition_match.group(1), re.I)
            partition = column_match.group(1) if column_match else None
        columns = [
            {
                "column_name": col["name"],
                "display_name": col.get("comment", ""),
                "description": col.get("comment", ""),
                "data_type": col["type"],
                "business_meaning": col.get("comment", "") or "⚠️ 待确认",
                "sensitive": any(token in col["name"].lower() for token in ("email", "phone", "mobile", "id_card")),
                "enum_values": [],
            }
            for col in parse_columns(ddl)
        ]
        layer = normalized.split(".", 1)[0] if "." in normalized else "unknown"
        return TableContext(
            table_name=normalized,
            warehouse_layer=layer,
            business_domain=infer_domain(normalized),
            grain=grain,
            partition_column=partition,
            columns=columns,
            evidence=[EvidenceRef(source="backend/data/all_ddls.json", evidence_level="verified")],
        )

    def search(self, question: str, limit: int = 8) -> list[TableContext]:
        query = question.lower()
        explicit = set(re.findall(r"\b(?:ads|dws|dwm|dwd|dim|ods)\.[a-z][a-z0-9_]*\b", query))
        layer_match = re.search(r"\b(ads|dws|dwm|dwd|dim|ods)\s*层", query)
        layer = layer_match.group(1) if layer_match else ""
        candidates = set(list_tables(layer))
        prefix = f"{layer}." if layer else ""
        candidates.update(name for name in self._snapshot_tables() if not prefix or name.startswith(prefix))
        tokens = {token for token in re.split(r"[^a-z0-9_\u4e00-\u9fff]+", query) if len(token) > 1}
        scored: list[tuple[int, str]] = []
        for name in candidates:
            lowered = name.lower()
            score = 100 if lowered in explicit else sum(1 for token in tokens if token in lowered)
            if score or layer_match:
                scored.append((score, name))
        result = []
        for _, name in sorted(scored, key=lambda row: (-row[0], row[1]))[:limit]:
            table = self.get(name)
            if table:
                result.append(table)
        return result
