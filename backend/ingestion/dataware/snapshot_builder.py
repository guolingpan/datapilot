"""Build a deterministic, provenance-rich snapshot from docs/dataware."""
from __future__ import annotations

import json
import hashlib
from dataclasses import dataclass
from pathlib import Path

from .metric_doc_parser import parse_document_metadata
from .scanner import scan_sources
from .secret_detector import contains_suspected_secret
from .schemas import AssetRecord, LineageEdgeRecord, SourceRef
from .sql_asset_parser import parse_sql_asset
from .streampark_mapping_parser import parse_streampark_mapping


STREAM_MAPPING = "flinkproject/java_FlinkProject_StreamPark任务映射表.md"


@dataclass(frozen=True)
class SnapshotBuildResult:
    source_count: int
    asset_count: int
    edge_count: int
    warning_count: int
    output_dir: Path


class DatawareSnapshotBuilder:
    def __init__(self, source_root: Path, output_dir: Path) -> None:
        self.source_root = source_root
        self.output_dir = output_dir

    def build(self) -> SnapshotBuildResult:
        assets: list[AssetRecord] = []
        edges: list[LineageEdgeRecord] = []
        tasks: list[dict] = []
        warnings: list[dict[str, str]] = []
        sources = scan_sources(self.source_root)

        for path, source in sources:
            try:
                text = path.read_text(encoding="utf-8")
            except (OSError, UnicodeError) as exc:
                warnings.append({"path": source.path, "code": "unreadable", "detail": type(exc).__name__})
                continue
            if contains_suspected_secret(text):
                warnings.append({"path": source.path, "code": "suspected_secret", "detail": "source excluded"})
                continue

            if source.path == STREAM_MAPPING:
                tasks.extend({**row, "source": source.to_dict()} for row in parse_streampark_mapping(text))

            if source.source_type == "sql":
                parsed = parse_sql_asset(text)
                asset = AssetRecord(source.sha256, "sql_asset", path.stem, source, parsed)
                assets.append(asset)
                for target in parsed["targets"]:
                    edges.extend(LineageEdgeRecord(upstream, target, source) for upstream in parsed["sources"])
            elif source.source_type == "documentation":
                metadata = parse_document_metadata(text)
                assets.append(AssetRecord(source.sha256, "documentation", path.stem, source, metadata))

        assets.sort(key=lambda item: (item.source.path, item.asset_id))
        unique_edges = {
            (edge.source_table, edge.target_table, edge.source.path): edge for edge in edges
        }
        edge_values = sorted(unique_edges.values(), key=lambda edge: (
            edge.target_table, edge.source_table, edge.source.path
        ))
        tasks.sort(key=lambda row: (str(row.get("streampark_job", "")), str(row.get("implementation", ""))))
        warnings.sort(key=lambda row: (row["path"], row["code"]))
        tables = sorted({
            table
            for asset in assets if asset.asset_type == "sql_asset"
            for key in ("targets", "sources") for table in asset.attributes.get(key, [])
        })

        self.output_dir.mkdir(parents=True, exist_ok=True)
        self._write("sql_assets.json", [asset.to_dict() for asset in assets if asset.asset_type == "sql_asset"])
        self._write("documents.json", [asset.to_dict() for asset in assets if asset.asset_type == "documentation"])
        self._write("tables.json", [{"table_name": table} for table in tables])
        self._write("lineage_edges.json", [edge.to_dict() for edge in edge_values])
        self._write("task_mappings.json", tasks)
        self._write("collection_warnings.json", warnings)
        manifest = {
            "schema_version": 1,
            "snapshot_id": hashlib.sha256("".join(
                source.sha256 for _, source in sources
            ).encode("ascii")).hexdigest(),
            "source_root": "docs/dataware",
            "source_count": len(sources),
            "asset_count": len(assets),
            "table_count": len(tables),
            "edge_count": len(edge_values),
            "task_mapping_count": len(tasks),
            "warning_count": len(warnings),
            "contains_source_bodies": False,
        }
        self._write("manifest.json", manifest)
        return SnapshotBuildResult(len(sources), len(assets), len(edge_values), len(warnings), self.output_dir)

    def _write(self, name: str, value: object) -> None:
        payload = json.dumps(value, ensure_ascii=False, indent=2, sort_keys=True) + "\n"
        (self.output_dir / name).write_text(payload, encoding="utf-8")
