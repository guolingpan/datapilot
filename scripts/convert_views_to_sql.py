"""
Convert us_view_columns.txt + us_views.md  →  CREATE VIEW .sql files
suitable for seed_view_lineage.py

Input (from docs/):
  us_view_columns.txt  TSV: "TABLE_SCHEMA"\t"TABLE_NAME"\t"COLUMN_NAME"\t"ORDINAL_POSITION"\t"COLUMN_COMMENT"
  us_views.md          Markdown pipe table: | schema | view_name | VIEW_DEFINITION |

Output:
  docs/us_views_sql/{schema}/{view_name}.sql   (one CREATE VIEW per file)

Usage:
  python scripts/convert_views_to_sql.py
  python scripts/convert_views_to_sql.py --views docs/us_views.md --columns docs/us_view_columns.txt --out docs/us_views_sql
"""
from __future__ import annotations

import argparse
import csv
import os
import re
import sys
from collections import defaultdict
from pathlib import Path

# ── Default paths (relative to project root) ──────────────────────────────────
_ROOT = Path(__file__).parent.parent
DEFAULT_VIEWS   = str(_ROOT / "docs" / "us_views.md")
DEFAULT_COLUMNS = str(_ROOT / "docs" / "us_view_columns.txt")
DEFAULT_OUT     = str(_ROOT / "docs" / "us_views_sql")

# Schemas we care about (same as seed_realtime_lineage.py)
VALID_SCHEMAS = {"ods", "src", "dwd", "dwm", "dws", "dim", "ads", "cms"}


# ── Loaders ────────────────────────────────────────────────────────────────────

def load_columns(path: str) -> dict[tuple[str, str], list[tuple[str, str]]]:
    """
    Parse TSV with quoted fields.
    Returns {(schema, table): [(col_name, comment), ...]} sorted by ORDINAL_POSITION.
    """
    buckets: dict[tuple[str, str], list[tuple[int, str, str]]] = defaultdict(list)

    with open(path, encoding="utf-8") as f:
        reader = csv.reader(f, delimiter="\t", quotechar='"')
        for row in reader:
            if not row:
                continue
            # Strip surrounding quotes that the CSV reader may leave
            row = [c.strip().strip('"') for c in row]
            if row[0].upper() in ("TABLE_SCHEMA", ""):
                continue  # header or empty
            if len(row) < 4:
                continue

            schema   = row[0].strip()
            table    = row[1].strip()
            col      = row[2].strip()
            try:
                pos  = int(row[3].strip())
            except ValueError:
                pos  = 9999
            comment  = row[4].strip() if len(row) > 4 else ""

            buckets[(schema, table)].append((pos, col, comment))

    return {
        key: [(col, cmt) for _, col, cmt in sorted(rows)]
        for key, rows in buckets.items()
    }


def load_views(path: str) -> dict[tuple[str, str], str]:
    """
    Parse multi-line markdown pipe table exported from StarRocks.

    Format observed:
        | schema | view_name | SELECT col1, col2
        FROM table1
        WHERE ...
        GROUP BY 1, 2 |
        | schema | view2 | SELECT ...

    Strategy: scan for lines that start a new record (begin with
    "| valid_schema |"), accumulate all text until the next record
    starts, strip the trailing "|".
    """
    content = Path(path).read_text(encoding="utf-8")

    # Regex that matches the opening pipe-row of a record
    # e.g.  "| ads          | ads_bi_active_retention_view             | "
    schemas_pat = "|".join(re.escape(s) for s in sorted(VALID_SCHEMAS, key=len, reverse=True))
    record_re = re.compile(
        r'^\|\s*(' + schemas_pat + r')\s*\|\s*(\w+)\s*\|',
        re.IGNORECASE | re.MULTILINE,
    )

    result: dict[tuple[str, str], str] = {}
    matches = list(record_re.finditer(content))

    for i, m in enumerate(matches):
        schema    = m.group(1).strip().lower()
        view_name = m.group(2).strip().lower()

        # SQL body: everything after the opening "| schema | name |" header
        body_start = m.end()
        body_end   = matches[i + 1].start() if i + 1 < len(matches) else len(content)
        body = content[body_start:body_end]

        # Strip surrounding whitespace and the trailing "|" delimiter
        body = body.strip().rstrip("|").rstrip()

        if body:
            result[(schema, view_name)] = body

    return result


# ── SQL builder ────────────────────────────────────────────────────────────────

def build_create_view(
    schema: str,
    view_name: str,
    columns: list[tuple[str, str]],
    select_body: str,
) -> str:
    """
    Reconstruct:
        CREATE VIEW `schema`.`view_name` (
          `col` COMMENT "...",
          ...
        ) AS
        SELECT ...;
    """
    header = f"CREATE VIEW `{schema}`.`{view_name}`"

    if columns:
        col_defs = []
        for col, comment in columns:
            if comment:
                col_defs.append(f"  `{col}` COMMENT \"{comment}\"")
            else:
                col_defs.append(f"  `{col}`")
        col_block = "(\n" + ",\n".join(col_defs) + "\n) AS"
        return f"{header}\n{col_block}\n{select_body};\n"
    else:
        return f"{header} AS\n{select_body};\n"


# ── Main ───────────────────────────────────────────────────────────────────────

def main() -> None:
    parser = argparse.ArgumentParser(
        description="Convert SR information_schema export → CREATE VIEW .sql files"
    )
    parser.add_argument("--views",   default=DEFAULT_VIEWS,   help="us_views.md 路径")
    parser.add_argument("--columns", default=DEFAULT_COLUMNS, help="us_view_columns.txt 路径")
    parser.add_argument("--out",     default=DEFAULT_OUT,     help="输出目录")
    args = parser.parse_args()

    print(f"读取列信息: {args.columns}")
    columns_map = load_columns(args.columns)
    print(f"  共 {len(columns_map)} 张视图的列信息")

    print(f"读取视图定义: {args.views}")
    views_map = load_views(args.views)
    print(f"  共 {len(views_map)} 条视图定义")

    out_base = Path(args.out)
    stats = {"written": 0, "skipped_schema": 0, "no_cols": 0}

    for (schema, view_name), select_body in sorted(views_map.items()):
        if schema not in VALID_SCHEMAS:
            stats["skipped_schema"] += 1
            continue

        columns = columns_map.get((schema, view_name), [])
        if not columns:
            stats["no_cols"] += 1

        sql = build_create_view(schema, view_name, columns, select_body)

        out_dir = out_base / schema
        out_dir.mkdir(parents=True, exist_ok=True)
        (out_dir / f"{view_name}.sql").write_text(sql, encoding="utf-8")
        stats["written"] += 1

    print(f"\n✅ 完成:")
    print(f"   生成 .sql 文件:          {stats['written']}")
    print(f"   跳过(schema不在白名单):  {stats['skipped_schema']}")
    print(f"   无列信息(靠SELECT alias推断): {stats['no_cols']}")
    print(f"   输出目录: {out_base.resolve()}")
    print(f"\n下一步:")
    print(f"   python scripts/seed_view_lineage.py --dir {out_base} --dry-run")
    print(f"   python scripts/seed_view_lineage.py --dir {out_base}")


if __name__ == "__main__":
    main()
