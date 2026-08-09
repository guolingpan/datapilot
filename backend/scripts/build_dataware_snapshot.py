"""CLI entrypoint for rebuilding the governed offline warehouse snapshot."""
from __future__ import annotations

import argparse
from pathlib import Path

from backend.ingestion.dataware import DatawareSnapshotBuilder


def main() -> int:
    project_root = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, default=project_root / "docs" / "dataware")
    parser.add_argument("--output", type=Path, default=project_root / "backend" / "data" / "warehouse_snapshot")
    args = parser.parse_args()
    result = DatawareSnapshotBuilder(args.source, args.output).build()
    print(
        f"snapshot built: sources={result.source_count}, assets={result.asset_count}, "
        f"edges={result.edge_count}, warnings={result.warning_count}, output={result.output_dir}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
