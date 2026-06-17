"""
Seed column-level lineage (col_map) for CREATE VIEW definitions onto Neo4j FLOWS_TO edges.

Supports:
  - CREATE VIEW [schema.]view_name (col1 COMMENT "...", ...) AS SELECT ...
  - CREATE VIEW [schema.]view_name AS SELECT ...  (alias-based matching)
  - Schema inferred from file path when omitted in CREATE VIEW statement
  - Multi-source views with table aliases (LEFT JOIN, etc.)

Column mapping uses positional alignment: the i-th column in the view column
list maps to the i-th SELECT expression, which resolves the alias-mismatch
problem (e.g. `latest_active_date` mapped via alias `hours_add(latest_active_date, 8)`).

Usage:
    python scripts/seed_view_lineage.py --file /path/to/view.sql
    python scripts/seed_view_lineage.py --dir /path/to/views --dry-run
    python scripts/seed_view_lineage.py --dir /path/to/views
"""
from __future__ import annotations

import argparse
import asyncio
import json
import os
import re
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from backend.db.lineage_store import LineageStore
from scripts.seed_colmap_lineage import (
    VALID_SCHEMAS,
    clean_sql,
    _skip_paren_block,
    _SOURCE_TABLE,
)

# ── Regex patterns ─────────────────────────────────────────────────────────────

_CREATE_VIEW_RE = re.compile(
    r'\bCREATE\s+(?:OR\s+REPLACE\s+)?VIEW\s+`?(\w+)`?(?:\s*\.\s*`?(\w+)`?)?',
    re.IGNORECASE,
)

# 3-part: `schema`.`table`.`col`  or  schema.table.col
_THREE_PART_COL_RE = re.compile(
    r'`?(\w+)`?\s*\.\s*`?(\w+)`?\s*\.\s*`?(\w+)`?'
)
# 2-part: `table`.`col`  or  alias.col
_TWO_PART_COL_RE = re.compile(r'`?(\w+)`?\s*\.\s*`?(\w+)`?')

# FROM/JOIN schema.table [AS] alias
_TABLE_ALIAS_RE = re.compile(
    r'\b(?:FROM|JOIN)\s+`?(\w+)`?\s*\.\s*`?(\w+)`?\s+(?:AS\s+)?`?(\w+)`?\b',
    re.IGNORECASE,
)


# ── Helpers ────────────────────────────────────────────────────────────────────

def _infer_schema(view_name: str, file_path: Path) -> str | None:
    """Infer schema from directory parts or view name prefix."""
    for part in reversed(file_path.parts):
        if part.lower() in VALID_SCHEMAS:
            return part.lower()
    # Fallback: name prefix (dim_xxx → dim)
    for schema in sorted(VALID_SCHEMAS, key=len, reverse=True):
        if view_name.startswith(schema + '_'):
            return schema
    return None


def _extract_view_col_names(sql: str, search_from: int) -> list[str]:
    """
    Parse the optional (col1 COMMENT "...", col2, ...) header after CREATE VIEW name.
    Returns ordered column names. Returns [] if no explicit column list.
    """
    rest = sql[search_from:]
    stripped = rest.lstrip()
    if not stripped.startswith('('):
        return []
    offset = len(rest) - len(stripped)
    start = search_from + offset
    end = _skip_paren_block(sql, start)
    # Column list must be followed by AS keyword (not a subquery)
    if not re.match(r'\s*\bAS\b', sql[end:], re.IGNORECASE):
        return []
    col_list_text = sql[start + 1: end - 1]
    return re.findall(r'`(\w+)`', col_list_text)


def _extract_view_select_exprs(sql: str) -> list[str]:
    """
    Locate 'AS SELECT' in a CREATE VIEW and extract the SELECT column
    expressions as a list (paren-depth tracking, stops at top-level FROM).
    """
    sql_upper = sql.upper()
    as_sel = re.search(r'\bAS\s+SELECT\b', sql_upper)
    if not as_sel:
        return []
    pos = sql_upper.index('SELECT', as_sel.start()) + len('SELECT')

    depth = 0
    buf: list[str] = []
    i = pos
    while i < len(sql):
        c = sql[i]
        if c == '(':
            depth += 1
            buf.append(c)
        elif c == ')':
            depth -= 1
            buf.append(c)
        elif depth == 0:
            ahead = sql_upper[i:i + 4]
            if ahead == 'FROM':
                pre = sql[i - 1] if i > 0 else ' '
                if not pre.isalnum() and pre != '_':
                    break
            buf.append(c)
        else:
            buf.append(c)
        i += 1

    select_text = ''.join(buf)
    exprs: list[str] = []
    current: list[str] = []
    depth = 0
    for c in select_text:
        if c == '(':
            depth += 1
            current.append(c)
        elif c == ')':
            depth -= 1
            current.append(c)
        elif c == ',' and depth == 0:
            exprs.append(''.join(current).strip())
            current = []
        else:
            current.append(c)
    if current:
        exprs.append(''.join(current).strip())
    return [e for e in exprs if e]


def _is_direct_col_ref(expr: str) -> bool:
    """
    True when the expression is a bare column reference (no function wrappers).
    Strips any trailing AS alias, then removes all identifier tokens; IDENTITY
    if nothing remains.
    """
    e = re.sub(r'\s+AS\s+.*$', '', expr, flags=re.IGNORECASE).strip()
    # Remove all chained identifier tokens (schema.table.col, bare words, numbers)
    e = re.sub(r'`?\w+`?(?:\s*\.\s*`?\w+`?)*', '', e).strip()
    return e == ''


def _extract_alias_map(sql: str, source_tables: set[str]) -> dict[str, str]:
    """Build {alias → full_table_name} from FROM/JOIN clauses."""
    result: dict[str, str] = {}
    for m in _TABLE_ALIAS_RE.finditer(sql):
        schema = m.group(1).lower()
        table = m.group(2).lower()
        alias = m.group(3).lower()
        full = f"{schema}.{table}"
        if full in source_tables:
            result[alias] = full
        # Also register unqualified table name as alias
        result[table] = full
    return result


def _source_from_expr(
    expr: str,
    source_tables: set[str],
    alias_map: dict[str, str],
) -> tuple[str, str, str] | None:
    """
    Extract (source_table, source_col, transform_type) from one SELECT expression.
    Priority: 3-part schema.table.col > 2-part alias.col.
    Returns None if no matching source table found.
    """
    short_to_full = {t.split('.')[1]: t for t in source_tables}
    col_refs: list[tuple[str, str]] = []

    # Pass 1: explicit 3-part references (schema.table.col or schema.alias.col)
    for m in _THREE_PART_COL_RE.finditer(expr):
        s, t, c = m.group(1).lower(), m.group(2).lower(), m.group(3).lower()
        full = f"{s}.{t}"
        if full in source_tables:
            col_refs.append((full, c))
        elif t in alias_map:
            # Pattern B: `ods`.`a`.`col` where `a` is a table alias, not a table name
            col_refs.append((alias_map[t], c))

    # Pass 2: 2-part alias.col or table.col
    if not col_refs:
        for m in _TWO_PART_COL_RE.finditer(expr):
            t, c = m.group(1).lower(), m.group(2).lower()
            full = alias_map.get(t) or short_to_full.get(t)
            if full:
                col_refs.append((full, c))

    if not col_refs:
        return None

    src_table, src_col = col_refs[0]
    transform_type = "IDENTITY" if _is_direct_col_ref(expr) else "TRANSFORMATION"
    return (src_table, src_col, transform_type)


_SQL_KEYWORDS = {
    'where', 'on', 'left', 'right', 'inner', 'outer', 'join', 'cross',
    'group', 'having', 'order', 'limit', 'union', 'and', 'or', 'not',
    'in', 'is', 'null', 'as', 'by', 'select', 'from', 'when', 'then',
    'else', 'end', 'case', 'distinct', 'all',
}


def _extract_inner_select_exprs(sql: str) -> list[str]:
    """
    Extract SELECT column expressions from a bare SELECT ... FROM ...
    (used for subquery bodies, not CREATE VIEW wrappers).
    """
    sql_upper = sql.upper()
    sel = re.search(r'\bSELECT\b', sql_upper)
    if not sel:
        return []
    pos = sel.end()

    depth = 0
    buf: list[str] = []
    i = pos
    while i < len(sql):
        c = sql[i]
        if c == '(':
            depth += 1
            buf.append(c)
        elif c == ')':
            depth -= 1
            buf.append(c)
        elif depth == 0:
            ahead = sql_upper[i:i + 4]
            if ahead == 'FROM':
                pre = sql[i - 1] if i > 0 else ' '
                if not pre.isalnum() and pre != '_':
                    break
            buf.append(c)
        else:
            buf.append(c)
        i += 1

    select_text = ''.join(buf)
    exprs: list[str] = []
    current: list[str] = []
    depth = 0
    for c in select_text:
        if c == '(':
            depth += 1
            current.append(c)
        elif c == ')':
            depth -= 1
            current.append(c)
        elif c == ',' and depth == 0:
            exprs.append(''.join(current).strip())
            current = []
        else:
            current.append(c)
    if current:
        exprs.append(''.join(current).strip())
    return [e for e in exprs if e]


def _extract_subquery_col_maps(
    sql: str,
    outer_sources: set[str],
) -> dict[str, dict[str, tuple[str, str, str]]]:
    """
    Scan sql for (SELECT ...) alias patterns (Patterns A and C).
    For each subquery, resolve its output columns to their real source tables.
    Returns {subq_alias: {output_col: (source_table, source_col, transform_type)}}
    """
    result: dict[str, dict[str, tuple[str, str, str]]] = {}
    i = 0
    while i < len(sql):
        if sql[i] != '(':
            i += 1
            continue

        end = _skip_paren_block(sql, i)
        inner = sql[i + 1:end - 1]

        if not re.match(r'\s*SELECT\b', inner, re.IGNORECASE):
            i = end
            continue

        # Find alias immediately after the closing paren
        rest = sql[end:].lstrip()
        alias_m = re.match(r'(?:AS\s+)?`?(\w+)`?\b', rest, re.IGNORECASE)
        if not alias_m:
            i = end
            continue
        alias = alias_m.group(1).lower()
        if alias in _SQL_KEYWORDS:
            i = end
            continue

        # Collect real source tables inside the subquery
        inner_sources: set[str] = set()
        for m in _SOURCE_TABLE.finditer(inner):
            s, t = m.group(1).lower(), m.group(2).lower()
            if s in VALID_SCHEMAS:
                inner_sources.add(f"{s}.{t}")

        # Fall back to outer sources if inner has none (e.g. schema-aliased FROM)
        effective_sources = inner_sources or outer_sources
        if not effective_sources:
            i = end
            continue

        inner_alias_map = _extract_alias_map(inner, effective_sources)
        inner_exprs = _extract_inner_select_exprs(inner)

        col_map: dict[str, tuple[str, str, str]] = {}
        for expr in inner_exprs:
            alias_name_m = re.search(r'\bAS\s+`?(\w+)`?\s*$', expr, re.IGNORECASE)
            if alias_name_m:
                out_col = alias_name_m.group(1).lower()
            else:
                tokens = re.findall(r'`?(\w+)`?', expr)
                out_col = tokens[-1].lower() if tokens else None
            if not out_col or out_col in _SQL_KEYWORDS:
                continue
            res = _source_from_expr(expr, effective_sources, inner_alias_map)
            if res:
                col_map[out_col] = res

        if col_map:
            result[alias] = col_map

        i = end

    return result


def _source_via_subquery(
    expr: str,
    subq_maps: dict[str, dict[str, tuple[str, str, str]]],
) -> tuple[str, str, str] | None:
    """
    Resolve expr by looking through subquery alias maps (Patterns A and C).
    Handles direct `alias.col` and expressions that contain `alias.col` references.
    """
    if not subq_maps:
        return None
    for m in _TWO_PART_COL_RE.finditer(expr):
        alias, col = m.group(1).lower(), m.group(2).lower()
        if alias in subq_maps and col in subq_maps[alias]:
            src_tbl, src_col, inner_type = subq_maps[alias][col]
            ttype = inner_type if _is_direct_col_ref(expr) else "TRANSFORMATION"
            return (src_tbl, src_col, ttype)
    return None


# ── Core parser ────────────────────────────────────────────────────────────────

def parse_view_colmap(raw_sql: str, file_path: Path) -> list[dict]:
    """
    Parse one CREATE VIEW SQL. Returns a list of edge dicts:
      [{"source_id": "sr:...", "target_id": "sr:...", "col_map": "<json>"}]
    """
    sql = clean_sql(raw_sql)

    view_m = _CREATE_VIEW_RE.search(sql)
    if not view_m:
        return []

    part1 = view_m.group(1).lower()
    part2 = view_m.group(2)
    if part2:
        view_schema, view_name = part1, part2.lower()
    else:
        view_name = part1
        view_schema = _infer_schema(view_name, file_path) or ''

    if not view_schema or view_schema not in VALID_SCHEMAS:
        return []

    view_full = f"{view_schema}.{view_name}"
    view_id = f"sr:{view_full}"

    # Collect source tables (exclude the view itself to avoid cycles)
    sources: set[str] = set()
    for m in _SOURCE_TABLE.finditer(sql):
        s, t = m.group(1).lower(), m.group(2).lower()
        if s in VALID_SCHEMAS:
            full = f"{s}.{t}"
            if full != view_full:
                sources.add(full)

    if not sources:
        return []

    # Extract column names from view header, and SELECT expressions
    view_cols = _extract_view_col_names(sql, view_m.end())
    select_exprs = _extract_view_select_exprs(sql)

    if not select_exprs:
        return []

    # Derive view column names from SELECT aliases when no explicit column list
    if not view_cols:
        view_cols = []
        for expr in select_exprs:
            alias_m = re.search(r'\bAS\s+`?(\w+)`?\s*$', expr, re.IGNORECASE)
            if alias_m:
                view_cols.append(alias_m.group(1).lower())
            else:
                tokens = re.findall(r'\b\w+\b', expr)
                view_cols.append(tokens[-1].lower() if tokens else '')

    # Positional alignment: trim to shorter list
    n = min(len(view_cols), len(select_exprs))
    view_cols = view_cols[:n]
    select_exprs = select_exprs[:n]

    alias_map = _extract_alias_map(sql, sources)
    subq_maps = _extract_subquery_col_maps(sql, sources)
    colmaps_by_source: dict[str, dict] = defaultdict(dict)

    for view_col, expr in zip(view_cols, select_exprs):
        if not view_col:
            continue
        result = _source_from_expr(expr, sources, alias_map)
        if not result:
            result = _source_via_subquery(expr, subq_maps)
        if result:
            src_tbl, src_col, ttype = result
            colmaps_by_source[src_tbl][view_col] = {"source": src_col, "type": ttype}

    if not colmaps_by_source:
        return []

    return [
        {
            "source_id": f"sr:{src}",
            "target_id": view_id,
            "col_map": json.dumps(cm, ensure_ascii=False),
        }
        for src, cm in colmaps_by_source.items()
    ]


# ── Batch processing ───────────────────────────────────────────────────────────

def build_view_colmaps(sql_dir: str) -> list[dict]:
    base = Path(sql_dir)
    all_edges: dict[str, dict] = {}
    stats = {"files": 0, "cols": 0, "edges": 0}

    for sql_file in sorted(base.rglob("*.sql")):
        try:
            raw = sql_file.read_text(encoding="utf-8", errors="replace")
        except Exception as e:
            print(f"  [WARN] 读取失败 {sql_file.name}: {e}")
            continue
        if not re.search(r'\bCREATE\s+(?:OR\s+REPLACE\s+)?VIEW\b', raw, re.IGNORECASE):
            continue

        edges = parse_view_colmap(raw, sql_file)
        if not edges:
            continue

        stats["files"] += 1
        for e in edges:
            key = f"{e['source_id']}→{e['target_id']}"
            if key in all_edges:
                # Merge: later files can add columns to the same edge
                existing = json.loads(all_edges[key]["col_map"])
                existing.update(json.loads(e["col_map"]))
                all_edges[key]["col_map"] = json.dumps(existing, ensure_ascii=False)
            else:
                all_edges[key] = e
                stats["edges"] += 1
            stats["cols"] += len(json.loads(e["col_map"]))

    result = list(all_edges.values())
    print(f"\n解析结果:")
    print(f"  视图 SQL 文件:    {stats['files']}")
    print(f"  列血缘追踪成功:   {stats['cols']}")
    print(f"  有效边(含colmap): {stats['edges']}")
    return result


# ── 单文件解析（含多个 CREATE VIEW）─────────────────────────────────────────────

def build_view_colmaps_from_file(sql_file: str) -> list[dict]:
    """
    从单个 SQL 文件（可含多个 CREATE VIEW）解析所有列级血缘。
    按 CREATE VIEW 关键字切分，每段独立解析后合并去重。
    """
    raw = Path(sql_file).read_text(encoding="utf-8", errors="replace")
    file_path = Path(sql_file)

    # 按 CREATE VIEW 切分：找到每个 CREATE VIEW 的起始位置
    splits = [m.start() for m in re.finditer(
        r'\bCREATE\s+(?:OR\s+REPLACE\s+)?VIEW\b', raw, re.IGNORECASE
    )]
    if not splits:
        print("未找到任何 CREATE VIEW 定义")
        return []

    segments = [raw[splits[i]: splits[i + 1] if i + 1 < len(splits) else len(raw)]
                for i in range(len(splits))]

    all_edges: dict[str, dict] = {}
    stats = {"views": 0, "cols": 0, "edges": 0}

    for seg in segments:
        edges = parse_view_colmap(seg, file_path)
        if not edges:
            continue
        stats["views"] += 1
        for e in edges:
            key = f"{e['source_id']}→{e['target_id']}"
            if key in all_edges:
                existing = json.loads(all_edges[key]["col_map"])
                existing.update(json.loads(e["col_map"]))
                all_edges[key]["col_map"] = json.dumps(existing, ensure_ascii=False)
            else:
                all_edges[key] = e
                stats["edges"] += 1
            stats["cols"] += len(json.loads(e["col_map"]))

    result = list(all_edges.values())
    print(f"\n解析结果:")
    print(f"  成功解析视图:     {stats['views']} / {len(segments)}")
    print(f"  列血缘追踪成功:   {stats['cols']}")
    print(f"  有效边(含colmap): {stats['edges']}")
    return result


# ── 从 colmaps 构建节点和边列表 ────────────────────────────────────────────────

def _build_nodes_and_edges(colmaps: list[dict]) -> tuple[list[dict], list[dict]]:
    """
    从 colmaps [{source_id, target_id, col_map}] 提取去重后的节点和边。
    - 节点 id 格式: sr:{schema}.{table}
    - 边: source_id → target_id，edge_type="create_view"
    """
    nodes: dict[str, dict] = {}
    edges: dict[str, dict] = {}

    def _ensure_node(node_id: str, is_view: bool = False) -> None:
        if node_id in nodes:
            return
        # node_id = "sr:schema.table"
        full_name = node_id.split(":", 1)[1] if ":" in node_id else node_id
        schema = full_name.split(".")[0] if "." in full_name else "unknown"
        obj_type = "view" if is_view else "table"
        nodes[node_id] = {
            "id": node_id,
            "node_type": "sr_table",
            "name": full_name,
            "layer": schema,
            "description": f"StarRocks {schema} 层{('视图' if is_view else '表')}",
            "meta_json": json.dumps({
                "system": "starrocks",
                "pipeline": "realtime",
                "object_type": obj_type,
            }),
        }

    for c in colmaps:
        src_id = c["source_id"]
        tgt_id = c["target_id"]
        _ensure_node(src_id, is_view=False)
        _ensure_node(tgt_id, is_view=True)
        key = f"{src_id}→{tgt_id}"
        if key not in edges:
            edges[key] = {
                "source_id": src_id,
                "target_id": tgt_id,
                "edge_type": "create_view",
                "label": "view_lineage",
            }

    return list(nodes.values()), list(edges.values())


# ── Async seeding ──────────────────────────────────────────────────────────────

async def seed(store: LineageStore, sql_source: str, dry_run: bool, is_file: bool = False) -> None:
    if is_file:
        print(f"\n读取视图文件: {sql_source}")
        colmaps = build_view_colmaps_from_file(sql_source)
    else:
        print(f"\n扫描目录: {sql_source}")
        colmaps = build_view_colmaps(sql_source)

    if not colmaps:
        print("无可写入数据")
        return

    nodes, edges = _build_nodes_and_edges(colmaps)

    if dry_run:
        print(f"\n[dry-run] 节点: {len(nodes)}  边: {len(edges)}  col_map: {len(colmaps)}")
        print("\n样例 (前3条):")
        for c in colmaps[:3]:
            print(f"  {c['source_id']} → {c['target_id']}")
            for k, v in list(json.loads(c["col_map"]).items())[:4]:
                print(f"    {k} ← {v['source']} [{v['type']}]")
        return

    await store.init()
    print("\n写入 Neo4j ...")

    # Step 1: 建/补全节点
    n_count = await store.bulk_upsert_nodes(nodes)
    print(f"  节点 upsert: {n_count}")

    # Step 2: 建边（FLOWS_TO）
    e_count = await store.bulk_upsert_edges(edges)
    print(f"  边   upsert: {e_count}")

    # Step 3: 写 col_map
    c_count = await store.bulk_upsert_colmap(colmaps)
    print(f"  col_map 写入: {c_count}")

    print(f"\n✅ 完成")
    await store.close()


async def main() -> None:
    parser = argparse.ArgumentParser(description="Seed CREATE VIEW column lineage into Neo4j")
    parser.add_argument("--dir",     default=None, help="含多个视图 .sql 文件的目录")
    parser.add_argument("--file",    default=None, help="单个 SQL 文件（可含多个 CREATE VIEW）")
    parser.add_argument("--dry-run", action="store_true", help="解析但不写入 Neo4j")
    args = parser.parse_args()

    if args.file and args.dir:
        print("错误: --file 和 --dir 不能同时使用")
        return
    if not args.file and not args.dir:
        parser.print_help()
        return

    store = LineageStore()
    if args.file:
        await seed(store, args.file, dry_run=args.dry_run, is_file=True)
    else:
        await seed(store, args.dir, dry_run=args.dry_run, is_file=False)


if __name__ == "__main__":
    asyncio.run(main())
