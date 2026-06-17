"""
Seed script: read docs/ddl建表.txt → enrich Neo4j sr_table nodes with column metadata.

Input TSV columns: TABLE_SCHEMA, TABLE_NAME, COLUMN_NAME, ORDINAL_POSITION,
                   DATA_TYPE, COLUMN_TYPE, COLUMN_COMMENT

For each table, the script:
  1. Builds a columns list sorted by ORDINAL_POSITION
  2. Upserts the corresponding sr:{schema}.{table} node in Neo4j, embedding
     the columns array in meta_json so downstream tooling can use it.
  3. Creates the node if it doesn't yet exist (e.g. ODS tables only reachable
     via Flink, not yet in the graph).

Usage:
    python scripts/seed_ddl_metadata.py
    python scripts/seed_ddl_metadata.py --file docs/ddl建表.txt --dry-run
"""
from __future__ import annotations

import argparse
import asyncio
import csv
import json
import os
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from backend.db.lineage_store import LineageStore

_ROOT = Path(__file__).parent.parent
DEFAULT_FILE = str(_ROOT / "docs" / "ddl建表.txt")

VALID_SCHEMAS = {"ods", "src", "dwd", "dwm", "dws", "dim", "ads", "cms"}


def load_columns(path: str) -> dict[tuple[str, str], list[dict]]:
    """
    Parse TSV → {(schema, table): [{"name", "type", "full_type", "comment"}, ...]}
    sorted by ORDINAL_POSITION.
    """
    buckets: dict[tuple[str, str], list[tuple[int, dict]]] = defaultdict(list)

    with open(path, encoding="utf-8") as f:
        reader = csv.reader(f, delimiter="\t", quotechar='"')
        for row in reader:
            if not row:
                continue
            row = [c.strip().strip('"') for c in row]
            if row[0].upper() in ("TABLE_SCHEMA", ""):
                continue
            if len(row) < 4:
                continue

            schema  = row[0].strip()
            table   = row[1].strip()
            col     = row[2].strip()
            try:
                pos = int(row[3].strip())
            except ValueError:
                pos = 9999
            dtype   = row[4].strip() if len(row) > 4 else ""
            ftype   = row[5].strip() if len(row) > 5 else dtype
            comment = row[6].strip() if len(row) > 6 else ""

            if schema not in VALID_SCHEMAS:
                continue

            buckets[(schema, table)].append((pos, {
                "name":      col,
                "type":      dtype,
                "full_type": ftype,
                "comment":   comment,
            }))

    return {
        key: [col for _, col in sorted(entries)]
        for key, entries in buckets.items()
    }


async def seed(store: LineageStore, col_map: dict[tuple[str, str], list[dict]], dry_run: bool) -> None:
    nodes: list[dict] = []

    for (schema, table), columns in sorted(col_map.items()):
        node_id = f"sr:{schema}.{table}"
        nodes.append({
            "id":        node_id,
            "node_type": "sr_table",
            "name":      f"{schema}.{table}",
            "layer":     schema,
            "description": f"StarRocks {schema} 层表",
            "meta_json": json.dumps({
                "system":   "starrocks",
                "pipeline": "realtime",
                "columns":  columns,
            }, ensure_ascii=False),
        })

    print(f"\n{'[dry-run] ' if dry_run else ''}准备更新 {len(nodes)} 张表的列元数据")

    if dry_run:
        for schema, table in sorted(col_map)[:5]:
            cols = col_map[(schema, table)]
            print(f"  sr:{schema}.{table}  ({len(cols)} 列)")
            for c in cols[:3]:
                print(f"    {c['name']} {c['full_type']}  # {c['comment']}")
            if len(cols) > 3:
                print(f"    ... ({len(cols) - 3} more)")
        return

    await store.init()
    count = await store.bulk_upsert_nodes(nodes)
    print(f"upsert 完成: {count} 个节点")
    await store.close()


async def main() -> None:
    parser = argparse.ArgumentParser(description="Enrich Neo4j sr_table nodes with DDL column metadata")
    parser.add_argument("--file",    default=DEFAULT_FILE, help="TSV 文件路径")
    parser.add_argument("--dry-run", action="store_true",  help="只打印，不写 Neo4j")
    args = parser.parse_args()

    print(f"读取: {args.file}")
    col_map = load_columns(args.file)
    total_cols = sum(len(v) for v in col_map.values())
    print(f"解析完成: {len(col_map)} 张表，{total_cols} 列")

    store = LineageStore()
    await seed(store, col_map, dry_run=args.dry_run)


if __name__ == "__main__":
    asyncio.run(main())
