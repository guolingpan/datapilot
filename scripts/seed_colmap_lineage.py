"""
Seed column-level lineage (col_map) onto existing Neo4j FLOWS_TO edges.

对每条已存在的 sr_table → sr_table 边，解析 SQL 文件提取字段级映射，
写入边的 col_map 属性（JSON 字符串）。

支持的 SQL 模式：
  - 简单 SELECT ... FROM table
  - WITH cte AS (...) SELECT ...  (CTE 展平)
  - UNION ALL 多分支
  - StarRocks MAP 构造器: map<type>{'key': col}
  - MAP 下标访问: bitmap_keys['key'] / int_keys['key'] / decimal_keys['key']

两路并行提取：
  Pass 1  sqlglot.lineage  —— 处理简单列 + CTE 路由列
  Pass 2  MAP 下标追踪    —— 处理所有 bitmap_union(bitmap_keys['X']) 类型的指标列

Usage:
    python scripts/seed_colmap_lineage.py
    python scripts/seed_colmap_lineage.py --dry-run
    python scripts/seed_colmap_lineage.py --file ads/ads_bi_core_data_base_1d.sql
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
from typing import Optional

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from backend.db.lineage_store import LineageStore

DEFAULT_SQL_DIR = "/Users/mac/Desktop/bigdata/realtimedatawarehouse/starrocks"
VALID_SCHEMAS   = {"ods", "src", "dwd", "dwm", "dws", "dim", "ads", "cms"}
SKIP_DIRS       = {"test"}
SKIP_KEYWORDS   = {"_bak", "_backup", "_old"}

# ── SQL preprocessing ─────────────────────────────────────────────────────────

_BLOCK_COMMENT = re.compile(r'/\*.*?\*/', re.DOTALL)
_LINE_COMMENT  = re.compile(r'--[^\n]*')
_TEMPLATE_VAR  = re.compile(r"'?\$\{[^}]+\}'?")
_PARTITION_CL  = re.compile(r'PARTITION\s*\([^)]+\)', re.IGNORECASE)
# Fix StarRocks date_sub/date_add(date, N) — sqlglot requires INTERVAL form
_DATE_ARITH    = re.compile(r'\bdate_(?:sub|add)\s*\([^()]*\)', re.IGNORECASE)
# Remove QUALIFY window-filter clause (StarRocks extension)
_QUALIFY_CL    = re.compile(r'\bqualify\s+\S[^\n]*', re.IGNORECASE)

_INSERT_TARGET = re.compile(
    r'\binsert\s+(?:overwrite|into)\s+`?(\w+)`?\s*\.\s*`?(\w+)`?',
    re.IGNORECASE,
)
_SOURCE_TABLE = re.compile(
    r'\b(?:from|join)\s+`?(\w+)`?\s*\.\s*`?(\w+)`?',
    re.IGNORECASE,
)


def clean_sql(raw: str) -> str:
    sql = _BLOCK_COMMENT.sub(' ', raw)
    sql = _LINE_COMMENT.sub(' ', sql)
    sql = _TEMPLATE_VAR.sub("'20240101'", sql)
    sql = _PARTITION_CL.sub('', sql)
    sql = re.sub(r'\bfinal\b', '', sql, flags=re.IGNORECASE)
    sql = _DATE_ARITH.sub("'20240101'", sql)
    sql = _QUALIFY_CL.sub('', sql)
    return sql


def extract_targets_and_sources(sql: str) -> tuple[set[str], set[str]]:
    targets: set[str] = set()
    for m in _INSERT_TARGET.finditer(sql):
        s, t = m.group(1).lower(), m.group(2).lower()
        if s in VALID_SCHEMAS:
            targets.add(f"{s}.{t}")

    sources: set[str] = set()
    for m in _SOURCE_TABLE.finditer(sql):
        s, t = m.group(1).lower(), m.group(2).lower()
        if s in VALID_SCHEMAS:
            n = f"{s}.{t}"
            if n not in targets:
                sources.add(n)
    return targets, sources


# ── Helpers ───────────────────────────────────────────────────────────────────

def classify_expr(sel_node) -> str:
    """IDENTITY / AGGREGATION / TRANSFORMATION from sqlglot SELECT item."""
    try:
        import sqlglot.expressions as _exp
        _AGG = (_exp.Count, _exp.Sum, _exp.Avg, _exp.Max, _exp.Min,
                _exp.CountIf, _exp.ApproxDistinct, _exp.Quantile,
                _exp.GroupConcat, _exp.ArrayAgg)
        expr = getattr(sel_node, 'expression', sel_node)
        if expr is None:
            return "IDENTITY"
        if any(isinstance(n, _AGG) for n in expr.walk()):
            return "AGGREGATION"
        if isinstance(expr, _exp.Column):
            return "IDENTITY"
        if isinstance(expr, _exp.Alias) and isinstance(expr.this, _exp.Column):
            return "IDENTITY"
        return "TRANSFORMATION"
    except Exception:
        return "IDENTITY"


def _find_insert_stmt(sql: str):
    import sqlglot
    from sqlglot import exp as _exp
    try:
        stmts = sqlglot.parse(sql, dialect="starrocks",
                               error_level=sqlglot.ErrorLevel.IGNORE)
    except Exception:
        return None
    for s in stmts:
        if s and isinstance(s, _exp.Insert):
            return s
    return None


def _collect_leaf_sources(
    lineage_node,
    short_to_full: dict,
    alias_to_full: dict | None = None,
) -> list[tuple[str, str]]:
    leaves: list[tuple[str, str]] = []
    seen: set[int] = set()
    alias_to_full = alias_to_full or {}

    def walk(node) -> None:
        nid = id(node)
        if nid in seen:
            return
        seen.add(nid)
        if not node.downstream:
            parts = node.name.rsplit(".", 1)
            if len(parts) == 2:
                prefix = parts[0].lower()
                # Try table name first, then alias resolution
                full = short_to_full.get(prefix) or alias_to_full.get(prefix)
                if full:
                    leaves.append((full, parts[1]))
        else:
            for child in node.downstream:
                walk(child)

    walk(lineage_node)
    return leaves


# Regex to extract table alias from FROM/JOIN: schema.table alias OR schema.table AS alias
_TABLE_ALIAS_RE = re.compile(
    r'\b(?:from|join)\s+`?(\w+)`?\s*\.\s*`?(\w+)`?\s+(?:as\s+)?(\w+)\b',
    re.IGNORECASE,
)


# ── CTE base table resolver ───────────────────────────────────────────────────

def _extract_cte_bases(
    insert_stmt,
    sources: set[str],
    short_to_full: dict[str, str],
) -> dict[str, list[str]]:
    """
    {cte_name: [ordered source tables found inside CTE body]}
    """
    import sqlglot.expressions as exp

    result: dict[str, list[str]] = {}
    body = getattr(insert_stmt, 'expression', None)
    with_clause = body if isinstance(body, exp.With) else insert_stmt.find(exp.With)
    if not with_clause:
        return result

    for cte in with_clause.expressions:
        name = ''
        try:
            name = (cte.alias or '').lower() or cte.alias_or_name.lower()
        except Exception:
            pass
        if not name:
            continue

        tables: list[str] = []
        seen_t: set[str] = set()
        for t in cte.find_all(exp.Table):
            db  = (t.db   or '').lower()
            tbl = (t.name or '').lower()
            if db and tbl:
                full = f"{db}.{tbl}"
                if full in sources and full not in seen_t:
                    tables.append(full)
                    seen_t.add(full)
            elif tbl:
                full = short_to_full.get(tbl)
                if full and full in sources and full not in seen_t:
                    tables.append(full)
                    seen_t.add(full)
        if tables:
            result[name] = tables

    return result


def _extract_cte_bases_regex(
    sql: str,
    sources: set[str],
    short_to_full: dict[str, str],
) -> dict[str, list[str]]:
    """
    Fallback: extract CTE base tables purely from SQL text.
    Finds WITH cte_name AS (...) blocks and collects schema.table inside them.
    """
    result: dict[str, list[str]] = {}
    cte_re = re.compile(r'\b(\w+)\s+as\s*\(', re.IGNORECASE)
    pos = 0
    with_m = re.search(r'\bwith\b', sql, re.IGNORECASE)
    if not with_m:
        return result

    pos = with_m.end()
    while pos < len(sql):
        cm = cte_re.match(sql, pos)
        if not cm:
            break
        cte_name = cm.group(1).lower()
        paren_start = cm.end() - 1  # position of '('
        # Skip matching parens to find end of CTE body
        depth = 0
        i = paren_start
        while i < len(sql):
            if sql[i] == '(':
                depth += 1
            elif sql[i] == ')':
                depth -= 1
                if depth == 0:
                    break
            i += 1
        cte_body = sql[paren_start:i + 1]

        # Collect source tables inside CTE body
        tables: list[str] = []
        seen_t: set[str] = set()
        for m in _SOURCE_TABLE.finditer(cte_body):
            s, t = m.group(1).lower(), m.group(2).lower()
            full = f"{s}.{t}"
            if full in sources and full not in seen_t:
                tables.append(full)
                seen_t.add(full)
        if tables:
            result[cte_name] = tables

        # Advance past this CTE
        pos = i + 1
        # Skip optional comma before next CTE
        rest = sql[pos:].lstrip()
        if not rest.startswith(','):
            break
        pos += len(sql[pos:]) - len(rest) + 1   # skip comma
        pos += len(sql[pos:]) - len(sql[pos:].lstrip())  # skip whitespace

    return result


# ── MAP key source index ──────────────────────────────────────────────────────

# StarRocks MAP constructor: map<K,V>{ 'key': col, ... }
_MAP_BLOCK_RE = re.compile(
    r'\bmap\s*<[^>]+>\s*\{([^}]*)\}',
    re.IGNORECASE | re.DOTALL,
)
_MAP_KV_RE = re.compile(r"""['\"](\w+)['\"][ \t]*:[ \t]*(\w+)""")

# MAP subscript: bitmap_keys['X'], int_keys['X'], decimal_keys['X']
_MAP_SUBSCRIPT_RE = re.compile(
    r'\b(?:bitmap|int|decimal)_keys\s*\[\s*[\'"](\w+)[\'"]\s*\]',
    re.IGNORECASE,
)

# Schema-qualified table reference in FROM/JOIN context
_SCHEMA_TABLE_CTX = re.compile(
    r'\b(?:from|join)\s+`?(\w+)`?\s*\.\s*`?(\w+)`?(?!\s*[<(])',
    re.IGNORECASE,
)
# Bare (unqualified) FROM — likely a CTE reference
_BARE_FROM_RE = re.compile(
    r'\bfrom\s+`?(\w+)`?\s*(?![.\(\`])',
    re.IGNORECASE,
)
_UNION_ALL_RE = re.compile(r'\bunion\s+all\b', re.IGNORECASE)


def _find_source_in_context(
    context: str,
    sources: set[str],
    short_to_full: dict[str, str],
    cte_bases: dict[str, list[str]],
    map_key: str | None = None,
    cte_col_source: dict | None = None,
) -> str | None:
    """Find the source table in the SQL context window after a MAP block.

    For CTE-backed branches, optionally resolves the source more precisely by
    inspecting the inner subquery expression for `map_key` and tracing referenced
    CTE columns through `cte_col_source`.
    """
    for m in _SCHEMA_TABLE_CTX.finditer(context):
        schema = m.group(1).lower()
        table  = m.group(2).lower()
        full = f"{schema}.{table}"
        if full in sources:
            return full
        alt = short_to_full.get(table)
        if alt and alt in sources:
            return alt

    for m in _BARE_FROM_RE.finditer(context):
        cte_name = m.group(1).lower()
        if cte_name in cte_bases and cte_bases[cte_name]:
            # Try to resolve the precise source table via inner subquery analysis
            if map_key and cte_col_source:
                precise = _resolve_map_key_in_inner_subquery(
                    context, map_key, cte_col_source
                )
                if precise:
                    return precise
            return cte_bases[cte_name][0]

    return None


def _resolve_map_key_in_inner_subquery(
    context: str,
    map_key: str,
    cte_col_source: dict,
) -> str | None:
    """
    Search the inner subquery SELECT for an expression aliased as `map_key`.
    Extract any CTE column references in that expression, look up their source
    tables in `cte_col_source`, and return the most-referenced non-dimension
    source table (prefer non-dim schema).
    """
    # Find 'FROM (' or 'from (' pattern to locate the inner subquery
    from_paren_re = re.compile(r'\bfrom\s*\(', re.IGNORECASE)
    fp_m = from_paren_re.search(context)
    if not fp_m:
        return None
    paren_start = fp_m.end() - 1   # position of '('
    end = _skip_paren_block(context, paren_start)
    inner = context[paren_start + 1: end - 1]

    # Find the expression for map_key: look for "<expr>  map_key" at comma depth 0
    # Extract the column list from SELECT up to FROM
    sel_m = re.search(r'\bSELECT\b', inner, re.IGNORECASE)
    if not sel_m:
        return None
    j = sel_m.end()
    depth = 0
    buf: list[str] = []
    while j < len(inner):
        c = inner[j]
        if c == '(':
            depth += 1
            buf.append(c)
        elif c == ')':
            depth -= 1
            buf.append(c)
        elif depth == 0:
            ahead = inner[j:j+4].upper()
            if ahead == 'FROM':
                pre = inner[j-1] if j > 0 else ' '
                if not pre.isalnum() and pre != '_':
                    break
            buf.append(c)
        else:
            buf.append(c)
        j += 1
    sel_text = ''.join(buf)

    # Split into individual column expressions
    items: list[str] = []
    cur: list[str] = []
    d = 0
    for c in sel_text:
        if c == '(':
            d += 1
            cur.append(c)
        elif c == ')':
            d -= 1
            cur.append(c)
        elif c == ',' and d == 0:
            items.append(''.join(cur).strip())
            cur = []
        else:
            cur.append(c)
    if cur:
        items.append(''.join(cur).strip())

    # Find the expression that aliases to map_key
    target_expr = None
    for item in items:
        tokens = re.split(r'\s+', item.strip())
        alias = tokens[-1] if tokens else ''
        if re.match(r'^\w+$', alias) and alias.lower() == map_key.lower():
            target_expr = item
            break
    if not target_expr:
        return None

    # Find all \w+ identifiers in the expression (excluding SQL keywords)
    _SQL_KW = {
        'bitmap_union', 'to_bitmap', 'if', 'and', 'or', 'not', 'null',
        'case', 'when', 'then', 'else', 'end', 'is', 'in', 'between',
        'select', 'from', 'where', 'group', 'by', 'having', 'as',
    }
    idents = {t.lower() for t in re.findall(r'\b[a-zA-Z_]\w*\b', target_expr)
              if t.lower() not in _SQL_KW and not t.isdigit()}

    # Count source tables for CTE columns found in the expression
    from collections import Counter
    table_votes: Counter = Counter()
    for ident in idents:
        info = cte_col_source.get(ident)
        if info:
            table_votes[info['table']] += 1

    if not table_votes:
        return None

    # Prefer non-dim source tables; among tied, pick most-referenced
    non_dim = {t: c for t, c in table_votes.items() if not t.startswith('dim.')}
    pool = non_dim if non_dim else dict(table_votes)
    return max(pool, key=lambda t: pool[t])


def _build_map_key_source_index(
    sql: str,
    sources: set[str],
    short_to_full: dict[str, str],
    cte_bases: dict[str, list[str]],
    cte_col_source: dict | None = None,
) -> dict[str, dict[str, str]]:
    """
    Scan every map<K,V>{'key': col} block in sql.

    For each key, the source table is determined by looking at the SQL that
    follows the MAP block up to the next UNION ALL (this is the FROM clause
    of the UNION branch that defines this metric).

    Returns:
        {map_key: {"table": schema.table, "col": src_col, "type": "AGGREGATION"}}
    """
    result: dict[str, dict[str, str]] = {}

    for m in _MAP_BLOCK_RE.finditer(sql):
        block_content = m.group(1)
        block_end     = m.end()

        next_union = _UNION_ALL_RE.search(sql, block_end)
        branch_end = next_union.start() if next_union else len(sql)
        context    = sql[block_end:branch_end]

        for kv in _MAP_KV_RE.finditer(block_content):
            key = kv.group(1)
            col = kv.group(2)
            if key in result:   # first defining branch wins
                continue
            # Resolve source table, passing key + cte_col_source for precision
            src_table = _find_source_in_context(
                context, sources, short_to_full, cte_bases,
                map_key=key, cte_col_source=cte_col_source,
            )
            if src_table:
                # Try to resolve a physical column in src_table.
                # The MAP value (col) is often a derived CTE alias that does not
                # exist as a real column — look it up in cte_col_source first.
                precise_col = col
                if cte_col_source:
                    entry = cte_col_source.get(col.lower())
                    if entry and entry.get("table") == src_table:
                        precise_col = entry["col"]
                result[key] = {
                    "table": src_table,
                    "col":   precise_col,
                    "type":  "AGGREGATION",
                }

    return result


# ── Outer SELECT extractor (regex paren-depth) ────────────────────────────────

def _skip_paren_block(sql: str, start: int) -> int:
    """
    Given that sql[start] == '(', return the index just after the matching ')'.
    """
    depth = 0
    i = start
    while i < len(sql):
        if sql[i] == '(':
            depth += 1
        elif sql[i] == ')':
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    return len(sql)


def _extract_outer_select_list(sql: str) -> list[tuple[str, str]]:
    """
    Locate the outermost SELECT (the INSERT target query), skip past any
    WITH clause, then extract the SELECT column list as (expression, alias) pairs.

    Works by tracking parenthesis depth so that nested subqueries and
    StarRocks map<K,V>{...} constructors do not confuse the parser.

    Returns [(expr_text, alias_name), ...]
    """
    sql_upper = sql.upper()

    # ── 1. Find INSERT keyword ────────────────────────────────────────────────
    ins_m = re.search(r'\bINSERT\b', sql_upper)
    if not ins_m:
        return []
    pos = ins_m.start()

    # ── 2. Skip INSERT target (schema.table) ─────────────────────────────────
    # Move past INSERT OVERWRITE/INTO schema.table
    m = re.search(
        r'\bINSERT\s+(?:OVERWRITE|INTO)\s+`?\w+`?\s*\.\s*`?\w+`?',
        sql_upper[pos:],
    )
    if m:
        pos += m.end()

    # ── 3. Optionally skip WITH clause ────────────────────────────────────────
    rest = sql_upper[pos:]
    with_m = re.search(r'\bWITH\b|\bSELECT\b', rest)
    if not with_m:
        return []

    kw = rest[with_m.start():with_m.start() + 4]
    if kw == 'WITH':
        # Skip over all CTEs: each is "name AS ( ... )"
        pos += with_m.end()
        while True:
            # Skip whitespace and commas
            skip = re.match(r'[\s,]*', sql[pos:])
            if skip:
                pos += skip.end()
            # Expect: cte_name AS (
            cte_m = re.match(r'\w+\s+AS\s*\(', sql_upper[pos:])
            if not cte_m:
                break
            paren_open = pos + cte_m.end() - 1
            pos = _skip_paren_block(sql, paren_open)
            # Check if a comma follows (more CTEs)
            comma_m = re.match(r'\s*,', sql[pos:])
            if not comma_m:
                break
            pos += comma_m.end()
        # Now pos should be just before the main SELECT
    else:
        pos += with_m.start()  # point to SELECT keyword

    # ── 4. Find outer SELECT keyword ─────────────────────────────────────────
    sel_m = re.search(r'\bSELECT\b', sql_upper[pos:])
    if not sel_m:
        return []
    pos += sel_m.end()   # pos is now just after SELECT

    # ── 5. Extract SELECT list up to top-level FROM ───────────────────────────
    # Collect characters, tracking paren depth.
    # Stop when we see FROM at depth == 0.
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
            # Check for FROM keyword (word boundary)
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

    # ── 6. Split SELECT text into individual column expressions ───────────────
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

    # ── 7. Extract alias from each expression ────────────────────────────────
    columns: list[tuple[str, str]] = []
    for expr in exprs:
        expr = expr.strip()
        if not expr:
            continue
        # The alias is the last whitespace-separated identifier token
        tokens = re.split(r'\s+', expr)
        alias = tokens[-1] if tokens else ''
        # Handle table.col implicit alias (no AS): extract part after last dot
        if '.' in alias and not re.match(r'^\w+$', alias):
            alias = alias.rsplit('.', 1)[-1].strip('`')
        if re.match(r'^\w+$', alias):
            columns.append((expr, alias))

    return columns


# ── Inner subquery alias map ──────────────────────────────────────────────────

def _build_inner_alias_map(sql: str, cte_names: set[str]) -> dict[str, str]:
    """
    Scan all paren-delimited blocks at any nesting depth for patterns like
    '(SELECT ... FROM cte_name ...)' and extract simple column renames from
    the SELECT list (e.g. 'user_country_code  country_code').

    Returns {tgt_alias: src_col_name}.
    """
    alias_map: dict[str, str] = {}
    if not cte_names:
        return alias_map

    inner_sel_re = re.compile(r'\bSELECT\b', re.IGNORECASE)
    bare_from_re = re.compile(
        r'\bFROM\s+(' + '|'.join(re.escape(n) for n in cte_names) + r')\b',
        re.IGNORECASE,
    )

    def _process_block(block: str) -> None:
        """Check if block selects FROM a CTE; if so, extract aliases. Then recurse into nested blocks."""
        # Extract aliases if this block directly selects from a CTE
        if bare_from_re.search(block):
            sel_m = inner_sel_re.search(block)
            if sel_m:
                sel_start = sel_m.end()
                sub_depth = 0
                buf: list[str] = []
                j = sel_start
                while j < len(block):
                    c = block[j]
                    if c == '(':
                        sub_depth += 1
                        buf.append(c)
                    elif c == ')':
                        sub_depth -= 1
                        buf.append(c)
                    elif sub_depth == 0:
                        ahead = block[j:j+4].upper()
                        if ahead == 'FROM':
                            pre = block[j-1] if j > 0 else ' '
                            if not pre.isalnum() and pre != '_':
                                break
                        buf.append(c)
                    else:
                        buf.append(c)
                    j += 1
                sel_text = ''.join(buf)
                inner_depth = 0
                cur: list[str] = []
                for c in sel_text:
                    if c == '(':
                        inner_depth += 1
                        cur.append(c)
                    elif c == ')':
                        inner_depth -= 1
                        cur.append(c)
                    elif c == ',' and inner_depth == 0:
                        _parse_simple_rename(''.join(cur).strip(), alias_map)
                        cur = []
                    else:
                        cur.append(c)
                if cur:
                    _parse_simple_rename(''.join(cur).strip(), alias_map)

        # Recurse into nested paren blocks regardless
        i = 0
        while i < len(block):
            if block[i] == '(':
                end = _skip_paren_block(block, i)
                nested = block[i+1:end-1]
                if nested:
                    _process_block(nested)
                i = end
            else:
                i += 1

    _process_block(sql)
    return alias_map


def _parse_simple_rename(item: str, alias_map: dict[str, str]) -> None:
    """
    If item looks like 'src_col  alias' (simple column rename), add to alias_map.
    Ignores expressions with function calls, operators, or literals.
    """
    item = item.strip()
    if not item or '(' in item or "'" in item or '+' in item or '*' in item:
        return
    tokens = re.split(r'\s+', item)
    if len(tokens) == 2:
        src, tgt = tokens
        if re.match(r'^\w+$', src) and re.match(r'^\w+$', tgt):
            alias_map[tgt.lower()] = src.lower()


# ── CTE column → source table resolver ───────────────────────────────────────

def _build_cte_col_source(
    insert_stmt,
    sources: set[str],
    short_to_full: dict[str, str],
    per_cte_out: dict | None = None,
) -> dict[str, dict[str, str]]:
    """
    For each column exposed by a CTE, trace it back to its source table.

    Handles the common pattern:
        WITH user_info AS (
          SELECT a.country_code AS user_country_code, ...
          FROM dim.dim_user_account_view a
          LEFT JOIN (SELECT ... FROM ads.ads_wide_user_create_v3_1d) b ON ...
        )

    Returns {cte_col_alias: {"table": src_table, "col": src_col, "type": TYPE}}

    If per_cte_out is provided, it is populated with
    {cte_name: {col_alias: entry}} for per-CTE lookups.
    """
    try:
        import sqlglot.expressions as exp
        from sqlglot.lineage import lineage as sql_lineage
    except ImportError:
        return {}

    result: dict[str, dict[str, str]] = {}
    body = getattr(insert_stmt, 'expression', None)
    with_clause = body if isinstance(body, exp.With) else insert_stmt.find(exp.With)
    if not with_clause:
        return result

    short_to_full_local = dict(short_to_full)

    for cte in with_clause.expressions:
        cte_name = ''
        try:
            cte_name = (cte.alias or '').lower() or cte.alias_or_name.lower()
        except Exception:
            pass

        cte_body_sel = cte.this if isinstance(cte.this, exp.Select) else None
        if not cte_body_sel:
            continue
        try:
            cte_sql = cte_body_sel.sql(dialect="starrocks")
        except Exception:
            continue

        # Build table alias → full name map for this CTE body
        alias_to_full: dict[str, str] = {}
        for m in _TABLE_ALIAS_RE.finditer(cte_sql):
            schema, tbl, alias_name = m.group(1).lower(), m.group(2).lower(), m.group(3).lower()
            alias_to_full[alias_name] = f"{schema}.{tbl}"

        for sel in cte_body_sel.selects:
            alias = sel.alias_or_name
            if not alias:
                continue
            try:
                lr = sql_lineage(alias, cte_sql, dialect="starrocks")
                leaves = _collect_leaf_sources(lr, short_to_full_local, alias_to_full)
            except Exception:
                leaves = []

            if leaves:
                full_tbl, src_col = leaves[0]
                entry = {
                    "table": full_tbl,
                    "col":   src_col,
                    "type":  classify_expr(sel),
                }
                result[alias.lower()] = entry
                if per_cte_out is not None and cte_name:
                    per_cte_out.setdefault(cte_name, {})[alias.lower()] = entry

    return result


# ── Main extraction function ──────────────────────────────────────────────────

def extract_col_lineage(sql: str, sources: set[str]) -> dict[str, dict[str, str]]:
    """
    Extract column-level lineage for one SQL file.

    Two-pass strategy:

    Pass A — MAP subscript tracer (pure regex, always works)
        Handles StarRocks UNION ALL + MAP constructor patterns:
            bitmap_union(bitmap_keys['new_user_v3_cnt'])  new_user_v3_cnt
        → scans every map<K,V>{'key': col} block and its FROM context.

    Pass B — sqlglot.lineage (works when sqlglot can parse the SQL)
        Handles simple SELECTs, CTE-routed dimension columns, CTEs.
        Skips gracefully if sqlglot cannot parse the SQL.

    Returns {target_col: {"table": schema.table, "col": src_col, "type": TYPE}}
    """
    try:
        from sqlglot.lineage import lineage as sql_lineage
        import sqlglot.expressions as exp
    except ImportError:
        return {}

    short_to_full: dict[str, str] = {
        (f.split(".")[1] if "." in f else f).lower(): f
        for f in sources
    }

    # ── A: MAP subscript tracer ───────────────────────────────────────────────

    # CTE bases: try sqlglot first, fall back to regex
    insert_stmt = _find_insert_stmt(sql)
    if insert_stmt is not None:
        cte_bases = _extract_cte_bases(insert_stmt, sources, short_to_full)
    else:
        cte_bases = _extract_cte_bases_regex(sql, sources, short_to_full)

    # Build CTE col source early so MAP key resolution can use it
    _early_cte_col_source = (
        _build_cte_col_source(insert_stmt, sources, short_to_full)
        if insert_stmt is not None else {}
    )

    map_key_source = _build_map_key_source_index(
        sql, sources, short_to_full, cte_bases,
        cte_col_source=_early_cte_col_source,
    )

    # Extract outer SELECT columns via regex depth-tracking (works even when
    # sqlglot cannot parse StarRocks MAP constructor or other specific syntax)
    outer_cols = _extract_outer_select_list(sql)

    result: dict[str, dict[str, str]] = {}

    for expr, alias in outer_cols:
        # Check MAP subscript
        mm = _MAP_SUBSCRIPT_RE.search(expr)
        if mm:
            key = mm.group(1)
            if key in map_key_source:
                result[alias] = map_key_source[key]
            # else: MAP key has no matching block (e.g. empty map{} — skip)
            continue

        # Non-MAP column: try sqlglot.lineage via Pass B (below)
        # We defer these to the sqlglot pass.

    # ── B: sqlglot.lineage for remaining columns ──────────────────────────────
    # Only run if sqlglot could parse the INSERT statement
    if insert_stmt is None:
        return result

    try:
        norm_sql = insert_stmt.sql(dialect="starrocks")
    except Exception:
        return result

    # Get the outer SELECT node (handle WITH wrapper)
    outer_expr = getattr(insert_stmt, 'expression', None)
    if isinstance(outer_expr, exp.With):
        outer_select_node = outer_expr.this
    else:
        outer_select_node = outer_expr

    # Reuse already-built CTE column → source mapping
    cte_col_source = _early_cte_col_source

    # Also build per-CTE col sources for CTE-qualified alias fallback
    # e.g.  ad.user_id AS match_uid  →  per_cte['ad']['user_id'] → dwd.xxx.user_id
    per_cte: dict[str, dict] = {}
    if insert_stmt is not None:
        _build_cte_col_source(insert_stmt, sources, short_to_full, per_cte_out=per_cte)

    # Build inner-subquery alias map for two-hop dimension-column resolution
    # e.g. outer 'country_code' ← inner 'user_country_code' ← CTE col
    cte_names = set(cte_bases.keys()) if cte_bases else set()
    inner_alias_map = _build_inner_alias_map(sql, cte_names)

    # Identify which aliases we still need (not yet resolved by MAP tracer)
    resolved = set(result.keys())

    # If sqlglot parsed the outer SELECT properly, use it; else use regex list
    if isinstance(outer_select_node, exp.Select):
        sel_items_data = [(sel.alias_or_name, None, sel) for sel in outer_select_node.selects]
    else:
        # sqlglot didn't parse main SELECT (MAP constructor blocks etc.);
        # use only the alias list from the regex extractor for Pass B
        sel_items_data = [(alias, expr, None) for expr, alias in outer_cols]

    for alias, _expr, sel in sel_items_data:
        if not alias or alias in resolved:
            continue

        # Skip MAP subscript columns (already handled in Pass A)
        expr_str = _expr or (sel.sql() if sel else '')
        if _MAP_SUBSCRIPT_RE.search(expr_str):
            continue

        leaf_sources: list[tuple[str, str]] = []

        # Try sqlglot.lineage (only when we have a fully-parsed SELECT item)
        if sel is not None:
            try:
                lr = sql_lineage(alias, norm_sql, dialect="starrocks")
                leaf_sources = _collect_leaf_sources(lr, short_to_full)
            except Exception:
                pass

        if leaf_sources:
            full_tbl, src_col = leaf_sources[0]
            result[alias] = {
                "table": full_tbl,
                "col":   src_col,
                "type":  classify_expr(sel) if sel else "IDENTITY",
            }
        elif alias.lower() in cte_col_source:
            # Direct CTE column name match (e.g. utm_source, short_play_code)
            result[alias] = cte_col_source[alias.lower()]
        elif alias.lower() in inner_alias_map:
            # Two-hop: outer_alias → inner_alias (CTE col) → source table
            cte_col = inner_alias_map[alias.lower()]
            if cte_col in cte_col_source:
                entry = dict(cte_col_source[cte_col])
                # Keep the original source column name (not the CTE alias)
                result[alias] = entry
        elif sel is not None and per_cte:
            # Pass C: CTE-qualified expression fallback.
            # Handles patterns like:  ad.user_id AS match_uid
            # where 'ad' is a CTE name and sqlglot failed to trace through it
            # (common with FULL JOIN or deeply nested CTE structures).
            try:
                raw_expr = sel.sql()
            except Exception:
                raw_expr = ''
            cte_qual_m = re.match(
                r'^`?(\w+)`?\s*\.\s*`?(\w+)`?\s*(?:AS\s+\S+\s*)?$',
                raw_expr.strip(), re.IGNORECASE,
            )
            if cte_qual_m:
                cte_ref = cte_qual_m.group(1).lower()
                col_ref = cte_qual_m.group(2).lower()
                if cte_ref in per_cte and col_ref in per_cte[cte_ref]:
                    result[alias] = per_cte[cte_ref][col_ref]

    return result


# ── Build edge col_maps ────────────────────────────────────────────────────────

def load_ddl_cols(ddl_file: str) -> dict[str, list[str]]:
    """
    Parse docs/ddl建表.txt → {"schema.table": ["col1", "col2", ...]} ordered by ORDINAL_POSITION.
    Used for positional alias → real-column-name remapping.
    """
    import csv as _csv
    from collections import defaultdict as _dd
    buckets: dict[str, list[tuple[int, str]]] = _dd(list)
    with open(ddl_file, encoding="utf-8") as f:
        reader = _csv.reader(f, delimiter="\t", quotechar='"')
        for row in reader:
            row = [c.strip().strip('"') for c in row]
            if not row or row[0].upper() in ("TABLE_SCHEMA", ""):
                continue
            if len(row) < 4:
                continue
            schema, table, col = row[0], row[1], row[2]
            try:
                pos = int(row[3])
            except ValueError:
                pos = 9999
            buckets[f"{schema}.{table}"].append((pos, col))
    return {k: [c for _, c in sorted(v)] for k, v in buckets.items()}


def _build_alias_remap(sql: str, target: str, ddl_cols: dict[str, list[str]]) -> dict[str, str]:
    """
    Return {sql_alias → ddl_col_name} for aliases whose position in the outer SELECT
    maps to a different DDL column name — i.e. the developer used the wrong alias.
    Only remaps aliases NOT already present in the DDL (alias mismatch cases).
    """
    tgt_ddl = ddl_cols.get(target)
    if not tgt_ddl:
        return {}
    outer = _extract_outer_select_list(sql)
    remap: dict[str, str] = {}
    tgt_ddl_set = {c.lower() for c in tgt_ddl}
    for i, (_, alias) in enumerate(outer):
        if i >= len(tgt_ddl):
            break
        ddl_col = tgt_ddl[i]
        if alias.lower() != ddl_col.lower() and alias.lower() not in tgt_ddl_set:
            remap[alias.lower()] = ddl_col
    return remap


def should_skip(path: Path) -> bool:
    if any(part in SKIP_DIRS for part in path.parts):
        return True
    fname = path.name.lower()
    return any(kw in fname for kw in SKIP_KEYWORDS)


def build_edge_colmaps(sql_dir: str, ddl_file: str | None = None) -> list[dict]:
    base = Path(sql_dir)
    edge_colmaps: dict[str, dict] = defaultdict(dict)
    stats = {"files": 0, "cols_traced": 0, "cols_failed": 0, "edges": 0, "remapped": 0}

    ddl_cols: dict[str, list[str]] = load_ddl_cols(ddl_file) if ddl_file else {}

    for sql_file in sorted(base.rglob("*.sql")):
        if should_skip(sql_file):
            continue
        try:
            raw = sql_file.read_text(encoding="utf-8", errors="replace")
        except Exception as e:
            print(f"  [WARN] 读取失败 {sql_file.name}: {e}")
            continue

        sql = clean_sql(raw)
        targets, sources = extract_targets_and_sources(sql)
        if not targets or not sources:
            continue

        col_lineage = extract_col_lineage(sql, sources)
        if not col_lineage:
            continue

        # Build positional alias → DDL column remap for each target.
        # Guard: skip any remap whose DDL target col is already resolved by another
        # alias in col_lineage (prevents false positives from position-shift drift).
        alias_remap: dict[str, str] = {}
        if ddl_cols:
            resolved_lower = {k.lower() for k in col_lineage}
            for target in targets:
                for alias, ddl_col in _build_alias_remap(sql, target, ddl_cols).items():
                    if ddl_col.lower() not in resolved_lower:
                        alias_remap[alias] = ddl_col

        stats["files"] += 1
        for target in targets:
            for target_col, src_info in col_lineage.items():
                src_table = src_info["table"]
                if src_table not in sources:
                    stats["cols_failed"] += 1
                    continue
                final_col = alias_remap.get(target_col.lower(), target_col)
                if final_col != target_col:
                    stats["remapped"] += 1
                key = f"sr:{src_table}→sr:{target}"
                edge_colmaps[key][final_col] = {
                    "source": src_info["col"],
                    "type":   src_info.get("type", "IDENTITY"),
                }
                stats["cols_traced"] += 1

    result = []
    for key, col_map in edge_colmaps.items():
        src_id, tgt_id = key.split("→", 1)
        result.append({
            "source_id": src_id,
            "target_id": tgt_id,
            "col_map":   json.dumps(col_map, ensure_ascii=False),
        })
    stats["edges"] = len(result)

    print(f"\n解析结果:")
    print(f"  SQL 文件:         {stats['files']}")
    print(f"  列血缘追踪成功:   {stats['cols_traced']}")
    print(f"  列无匹配源表跳过: {stats['cols_failed']}")
    print(f"  alias→DDL重映射:  {stats['remapped']}")
    print(f"  有效边(含colmap): {stats['edges']}")
    return result


# ── Debug helper ─────────────────────────────────────────────────────────────

def debug_single_file(path: str) -> None:
    raw = Path(path).read_text(encoding="utf-8", errors="replace")
    sql = clean_sql(raw)
    targets, sources = extract_targets_and_sources(sql)
    print(f"Target tables : {targets}")
    print(f"Source tables : {sorted(sources)}")
    col_lineage = extract_col_lineage(sql, sources)
    print(f"\nColumn lineage ({len(col_lineage)} columns):")
    for col, info in sorted(col_lineage.items()):
        print(f"  {col:45s} ← {info['table']}.{info['col']}  [{info.get('type','?')}]")


# ── Main ──────────────────────────────────────────────────────────────────────

_DEFAULT_DDL_FILE = str(Path(__file__).parent.parent / "docs" / "ddl建表.txt")


async def seed(store: LineageStore, sql_dir: str, dry_run: bool, ddl_file: str | None = None) -> None:
    print(f"\n扫描目录: {sql_dir}")
    if ddl_file:
        print(f"DDL 文件:  {ddl_file}")
    colmaps = build_edge_colmaps(sql_dir, ddl_file=ddl_file)

    if dry_run:
        print("\n[dry-run] 前5条样例:")
        for c in colmaps[:5]:
            print(f"  {c['source_id']} → {c['target_id']}")
            for k, v in list(json.loads(c["col_map"]).items())[:4]:
                print(f"    {k} ← {v}")
        return

    print("\n写入 Neo4j col_map...")
    await store.init()
    count = await store.bulk_upsert_colmap(colmaps)
    print(f"完成: {count} 条边已更新 col_map")
    await store.close()


async def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dir",     default=DEFAULT_SQL_DIR)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--ddl",     default=_DEFAULT_DDL_FILE,
                        help="DDL TSV 文件路径，用于 alias→列名 positional 修正")
    parser.add_argument("--no-ddl",  action="store_true",
                        help="不使用 DDL positional 修正（兼容旧行为）")
    parser.add_argument("--file",    default=None,
                        help="Debug a single SQL file without writing to Neo4j")
    args = parser.parse_args()

    if args.file:
        debug_single_file(args.file)
        return

    ddl_file = None if args.no_ddl else args.ddl
    store = LineageStore()
    await seed(store, args.dir, dry_run=args.dry_run, ddl_file=ddl_file)


if __name__ == "__main__":
    asyncio.run(main())
