"""
SQL Lineage Extraction Service — Phase 1 Core Engine

Responsibilities:
  1. Pre-process StarRocks/Spark SQL files (strip DDL comments, replace template vars)
  2. Parse SQL with SQLGlot (dialect: starrocks / spark)
  3. Extract table-level and column-level lineage from INSERT...SELECT statements
  4. Emit OpenLineage-compatible RunEvent JSON
  5. Convert RunEvents to AntV G6 graph data for frontend rendering

Supported SQL patterns (from batchdatawarehouse + RealtimeDataWareHouse):
  - INSERT OVERWRITE table SELECT ...                  (StarRocks)
  - INSERT OVERWRITE TABLE table SELECT ...            (Spark/Hive)
  - INSERT OVERWRITE table PARTITION(...) SELECT ...   (both)
  - WITH cte AS (...) INSERT OVERWRITE ...             (both)
  - UNION ALL multi-source                             (both)
  - Multi-level subqueries                             (both)
"""

from __future__ import annotations

import os
import re
import logging
import time
from pathlib import Path
from typing import Any, Dict, Generator, List, Optional, Set, Tuple
from uuid import uuid4

import sqlglot
import sqlglot.expressions as exp
from sqlglot.lineage import lineage as sqlglot_lineage, Node as LineageNode

from backend.core.sql_dialect import (
    EXECUTION_DIALECT,
    PARSE_DIALECT,
    SPARK_DIALECT,
    parse_one_sql,
    parse_sql,
)
from backend.models.lineage import (
    BatchLineageResult,
    ColumnLineageDatasetFacet,
    ColumnLineageField,
    Dataset,
    DatasetFacets,
    EventType,
    G6Edge,
    G6LineageGraph,
    G6Node,
    InputColumnRef,
    Job,
    JobFacets,
    LayerType,
    LineageRunEvent,
    ManualLineagePatch,
    Run,
    SqlFileLineageResult,
    WarehouseType,
)

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# UDF Mappings (loaded lazily from backend/data/udf_mappings.yaml)
# ---------------------------------------------------------------------------

_UDF_MAPPINGS: Optional[Dict[str, List[int]]] = None   # {func_name_lower: [arg_positions]}


def _load_udf_mappings() -> Dict[str, List[int]]:
    """
    Load UDF dependency column mappings from backend/data/udf_mappings.yaml.
    Returns {function_name_lower: [arg_positions]}.
    Cached after first load; returns {} on any error.
    """
    global _UDF_MAPPINGS
    if _UDF_MAPPINGS is not None:
        return _UDF_MAPPINGS

    yaml_path = Path(__file__).parent.parent / "data" / "udf_mappings.yaml"
    if not yaml_path.exists():
        _UDF_MAPPINGS = {}
        return _UDF_MAPPINGS

    try:
        import yaml  # pyyaml is available in the environment
        with open(yaml_path, encoding="utf-8") as f:
            data = yaml.safe_load(f) or {}
        _UDF_MAPPINGS = {
            m["function_name"].lower(): m.get("depends_columns", [])
            for m in data.get("mappings", [])
            if m.get("function_name")
        }
        logger.info("UDF mappings loaded: %d functions", len(_UDF_MAPPINGS))
    except Exception as exc:
        logger.warning("Failed to load UDF mappings from %s: %s", yaml_path, exc)
        _UDF_MAPPINGS = {}
    return _UDF_MAPPINGS


def _get_udf_input_refs(
    expr: exp.Expression,
    namespace: str,
) -> Optional[List[InputColumnRef]]:
    """
    If `expr` is an exp.Anonymous (unknown UDF) with a matching entry in
    udf_mappings.yaml, extract column references at the declared argument
    positions and return them as InputColumnRef objects.

    Returns None when the expression is not a mapped UDF.
    """
    if not isinstance(expr, exp.Anonymous):
        return None

    func_name = (expr.name or "").lower()
    mappings = _load_udf_mappings()
    depends_positions = mappings.get(func_name)
    if depends_positions is None:
        return None

    refs: List[InputColumnRef] = []
    args: List[Any] = list(expr.expressions)
    for pos in depends_positions:
        if pos < len(args):
            for col_ref in args[pos].find_all(exp.Column):
                if col_ref.name:
                    refs.append(InputColumnRef(
                        namespace=namespace,
                        name=col_ref.table or "unknown",
                        field=col_ref.name,
                    ))
    return refs or None


# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

NAMESPACE_STARROCKS = "starrocks"
NAMESPACE_SPARK = "spark"

_LAYER_PREFIXES = {
    "ods": LayerType.ODS,
    "dwd": LayerType.DWD,
    "dwm": LayerType.DWM,
    "dws": LayerType.DWS,
    "ads": LayerType.ADS,
    "dim": LayerType.DIM,
}

# Template variable pattern: ${date_var}, ${common_var}, etc.
# Match both quoted ('${var}') and bare (${var}) forms
_TEMPLATE_VAR_QUOTED_RE = re.compile(r"""['"](\$\{[^}]+\})['"]""")
_TEMPLATE_VAR_RE = re.compile(r"\$\{[^}]+\}")

# SET session-level statements (StarRocks)
_SET_STMT_RE = re.compile(
    r"^\s*set\s+[a-zA-Z_][a-zA-Z0-9_]*\s*=\s*[^\n;]+[;\n]?",
    re.IGNORECASE | re.MULTILINE,
)

# date_sub/date_add with bare integer (Hive/Spark shorthand)
# date_sub('2025-01-01', 7)  → date_sub('2025-01-01', interval 7 day)
# date_sub('2025-01-01', -1) → date_sub('2025-01-01', interval 1 day)  (becomes add)
_DATE_FUNC_SHORTHAND_RE = re.compile(
    r"\b(date_sub|date_add)\s*\(([^,]+),\s*(-?\d+)\s*\)",
    re.IGNORECASE,
)


# ---------------------------------------------------------------------------
# SQL Pre-processing
# ---------------------------------------------------------------------------

def preprocess_sql(raw_sql: str) -> str:
    """
    Clean up a raw SQL file so SQLGlot can parse the DML statements cleanly.

    Steps:
      1. Remove block comments (/* ... */) that wrap DDL CREATE TABLE definitions
      2. Replace template variables ${var} with safe literal placeholders
      3. Remove SET session directives
      4. Collapse excess blank lines
    """
    # Step 1: remove block comments
    sql = re.sub(r"/\*.*?\*/", " ", raw_sql, flags=re.DOTALL)

    # Step 2: replace template variables with a safe date literal.
    # Handle quoted forms first: '${date_var}' or "${date_var}" → '2025-01-01'
    sql = _TEMPLATE_VAR_QUOTED_RE.sub("'2025-01-01'", sql)
    # Then replace any remaining bare ${var} → '2025-01-01'
    sql = _TEMPLATE_VAR_RE.sub("'2025-01-01'", sql)

    # Step 3: remove SET ... statements
    sql = _SET_STMT_RE.sub("", sql)

    # Step 4: normalize date_sub/date_add(date, N) → date_sub(date, INTERVAL N DAY)
    # Negative values are swapped: date_sub(d, -N) → date_add(d, interval N day)
    def _normalize_date_func(m: re.Match) -> str:
        func, arg, n_str = m.group(1), m.group(2), m.group(3)
        n = int(n_str)
        if n < 0:
            # flip sign and function
            opposite = "date_add" if func.lower() == "date_sub" else "date_sub"
            return f"{opposite}({arg}, interval {abs(n)} day)"
        return f"{func}({arg}, interval {n} day)"

    sql = _DATE_FUNC_SHORTHAND_RE.sub(_normalize_date_func, sql)

    # Step 5: collapse excess whitespace
    sql = re.sub(r"\n{3,}", "\n\n", sql).strip()

    return sql


# ---------------------------------------------------------------------------
# Dialect detection
# ---------------------------------------------------------------------------

def detect_dialect(file_path: str) -> Tuple[str, WarehouseType]:
    """
    Infer SQL dialect and warehouse type from the file path.

    batchdatawarehouse/spark/** → spark dialect, BATCH warehouse
    RealtimeDataWareHouse/starrocks/** → starrocks dialect, REALTIME warehouse
    """
    path_lower = file_path.lower().replace("\\", "/")
    if "realtimewarehouse" in path_lower or "realtimeda" in path_lower or "/starrocks/" in path_lower:
        return EXECUTION_DIALECT, WarehouseType.REALTIME
    if "batchdatawarehouse" in path_lower or "/spark/" in path_lower:
        return SPARK_DIALECT, WarehouseType.BATCH
    return EXECUTION_DIALECT, WarehouseType.UNKNOWN


# ---------------------------------------------------------------------------
# Table name helpers
# ---------------------------------------------------------------------------

def _table_full_name(tbl: exp.Table) -> Optional[str]:
    """Return 'schema.table_name' or 'table_name' from a Table expression."""
    name = tbl.name
    if not name:
        return None
    db = tbl.db
    return f"{db}.{name}" if db else name


def _infer_layer(table_full_name: str) -> LayerType:
    prefix = table_full_name.split(".")[0].lower()
    return _LAYER_PREFIXES.get(prefix, LayerType.UNKNOWN)


def _make_dataset(
    full_name: str,
    namespace: str,
    warehouse: WarehouseType,
    column_lineage: Optional[ColumnLineageDatasetFacet] = None,
) -> Dataset:
    facets = DatasetFacets(columnLineage=column_lineage)
    return Dataset(
        namespace=namespace,
        name=full_name,
        facets=facets,
        layer=_infer_layer(full_name),
        warehouse=warehouse,
    )


# ---------------------------------------------------------------------------
# Insert statement analysis
# ---------------------------------------------------------------------------

def _extract_insert_target(stmt: exp.Insert) -> Optional[str]:
    """Extract the fully-qualified target table name from an INSERT statement."""
    tbl = stmt.find(exp.Table)
    if tbl is None:
        return None
    return _table_full_name(tbl)


def _collect_source_tables(stmt: exp.Expression, target: Optional[str]) -> Set[str]:
    """
    Walk the AST and collect all source table names (excluding the INSERT target).

    Skips CTEs by name so that CTE references don't appear as source tables.
    """
    # Collect CTE names to exclude
    cte_names: Set[str] = set()
    for cte in stmt.find_all(exp.CTE):
        if cte.alias:
            cte_names.add(cte.alias.lower())

    source_tables: Set[str] = set()

    # The first Table in an INSERT is the target — skip it
    first = True
    for tbl in stmt.find_all(exp.Table):
        full = _table_full_name(tbl)
        if not full:
            continue
        if first:
            first = False
            if full == target:
                continue
        # Skip CTE references (no schema prefix and name matches a CTE)
        if "." not in full and full.lower() in cte_names:
            continue
        if full != target:
            source_tables.add(full)

    return source_tables


# ---------------------------------------------------------------------------
# Column-level lineage extraction
# ---------------------------------------------------------------------------

def _collect_output_columns(stmt: exp.Insert) -> List[Tuple[str, exp.Expression]]:
    """
    Return [(output_col_name, expr), ...] for the SELECT list inside the INSERT.

    Handles:
      - Named aliases: col AS alias  → alias
      - Bare column refs: a.user_id  → user_id
      - Positional columns in GROUP BY (can't resolve — skipped at column level)
    """
    select = stmt.find(exp.Select)
    if select is None:
        return []

    results: List[Tuple[str, exp.Expression]] = []
    for expr in select.expressions:
        if isinstance(expr, exp.Alias):
            col_name = expr.alias or str(expr.this)
            results.append((col_name, expr.this))
        elif isinstance(expr, exp.Column):
            results.append((expr.name, expr))
        elif isinstance(expr, exp.Star):
            results.append(("*", expr))
        else:
            # Aggregates, function calls without alias — use string repr as name
            col_name = expr.alias_or_name or str(expr)[:64]
            results.append((col_name, expr))
    return results


def _lineage_node_to_input_refs(
    node: LineageNode,
    namespace: str,
) -> List[InputColumnRef]:
    """
    Recursively walk a SQLGlot lineage Node and collect all leaf source columns.
    """
    refs: List[InputColumnRef] = []
    _walk_node(node, namespace, refs, depth=0)
    return refs


def _walk_node(
    node: LineageNode,
    namespace: str,
    refs: List[InputColumnRef],
    depth: int,
) -> None:
    if depth > 20:
        return
    if not node.downstream:
        # Leaf node — extract table + column
        src_name = node.source_name or ""
        col = node.name.split(".")[-1] if node.name else ""

        # Try to get table from the source expression
        if isinstance(node.source, exp.Table):
            tbl_full = _table_full_name(node.source)
            if tbl_full and col:
                refs.append(InputColumnRef(namespace=namespace, name=tbl_full, field=col))
                return
        if src_name and col:
            refs.append(InputColumnRef(namespace=namespace, name=src_name, field=col))
    else:
        for child in node.downstream:
            _walk_node(child, namespace, refs, depth + 1)


def _infer_transformation_type(expr: exp.Expression) -> Tuple[str, str]:
    """
    Classify the transformation type and produce a human-readable description.
    Returns (transformation_type, description).
    """
    if isinstance(expr, exp.Column):
        return "IDENTITY", ""
    if isinstance(expr, (exp.Count, exp.Sum, exp.Avg, exp.Max, exp.Min,
                          exp.AggFunc, exp.Anonymous)):
        return "AGGREGATION", str(expr)[:120]
    if isinstance(expr, exp.Cast):
        return "TRANSFORMATION", f"CAST({str(expr.this)[:60]} AS {expr.to})"
    if isinstance(expr, (exp.Concat, exp.DPipe)):
        return "TRANSFORMATION", "concat(...)"
    if isinstance(expr, exp.If):
        return "TRANSFORMATION", "if(...)"
    if isinstance(expr, exp.Coalesce):
        return "TRANSFORMATION", "coalesce(...)"
    if isinstance(expr, exp.MD5):
        return "TRANSFORMATION", "md5(...)"
    return "TRANSFORMATION", str(expr)[:120]


def _build_schema_from_ddls(
    ddl_map: Dict[str, str],
) -> Dict[str, Dict[str, str]]:
    """
    Build a SQLGlot-compatible schema dict from a map of {table_name: DDL_string}.

    SQLGlot's `lineage()` accepts a schema parameter in the form:
        {"db.table": {"col1": "TYPE", "col2": "TYPE", ...}}
    This enables accurate column-to-table attribution when multiple tables share
    the same column name (e.g. both table_a and table_b have a `user_id` column).

    Returns:
        {"schema.table": {"col1": "TEXT", "col2": "TEXT", ...}}

    Limitation (measured on sqlglot 29.0.1):
        `sqlglot.lineage()` stops at a Placeholder node for *unqualified*
        columns in multi-table queries, even when a schema is provided.
        Schema injection therefore mainly safeguards qualified column paths
        (a.user_id) and must not be relied upon to disambiguate bare column
        names; the AST-walk fallback in extract_column_lineage() covers the
        failure case.
    """
    schema: Dict[str, Dict[str, str]] = {}
    for table_name, ddl in ddl_map.items():
        try:
            parsed = parse_one_sql(ddl, error_level=sqlglot.ErrorLevel.RAISE)
            if isinstance(parsed, exp.Create):
                cols = {
                    col_def.name: str(col_def.args.get("kind", "TEXT") or "TEXT")
                    for col_def in parsed.find_all(exp.ColumnDef)
                    if col_def.name
                }
                if cols:
                    schema[table_name] = cols
        except Exception as exc:
            logger.debug("Skipping schema for %s (DDL parse failed): %s", table_name, exc)
    return schema


def extract_column_lineage(
    sql: str,
    stmt: exp.Insert,
    namespace: str,
    cte_names: Set[str],
    schema_map: Optional[Dict[str, Dict[str, str]]] = None,
) -> Dict[str, ColumnLineageField]:
    """
    Extract column-level lineage for every output column in the INSERT's SELECT list.

    Args:
        schema_map: Optional SQLGlot schema dict from _build_schema_from_ddls().
                    Kept for qualified column attribution; see the limitation
                    note on _build_schema_from_ddls for unqualified columns.

    Returns: {output_col_name: ColumnLineageField}
    """
    output_cols = _collect_output_columns(stmt)
    fields: Dict[str, ColumnLineageField] = {}

    for col_name, col_expr in output_cols:
        if col_name == "*" or not col_name:
            continue

        trans_type, trans_desc = _infer_transformation_type(col_expr)
        input_refs: List[InputColumnRef] = []

        # For known UDFs, extract input refs from argument positions directly
        udf_refs = _get_udf_input_refs(col_expr, namespace)
        if udf_refs is not None:
            input_refs = udf_refs
            fields[col_name] = ColumnLineageField(
                inputFields=input_refs,
                transformationType=trans_type,
                transformationDescription=trans_desc or None,
            )
            continue

        try:
            node = sqlglot_lineage(
                col_name, sql, dialect=PARSE_DIALECT,
                schema=schema_map if schema_map else None,
            )
            input_refs = _lineage_node_to_input_refs(node, namespace)
            # Deduplicate
            seen: Set[Tuple[str, str, str]] = set()
            unique_refs: List[InputColumnRef] = []
            for r in input_refs:
                key = (r.namespace, r.name, r.field)
                if key not in seen and "." in r.name:
                    seen.add(key)
                    # Filter out CTE references
                    tbl_short = r.name.split(".")[-1].lower()
                    if tbl_short not in cte_names:
                        unique_refs.append(r)
            input_refs = unique_refs
        except Exception as exc:
            logger.debug("Column lineage failed for '%s': %s", col_name, exc)
            # Fall back: collect all column refs from the expression
            for col_ref in col_expr.find_all(exp.Column):
                ref_name = col_ref.name
                ref_tbl_alias = col_ref.table
                if ref_name:
                    input_refs.append(
                        InputColumnRef(namespace=namespace, name=ref_tbl_alias or "unknown", field=ref_name)
                    )

        fields[col_name] = ColumnLineageField(
            inputFields=input_refs,
            transformationType=trans_type,
            transformationDescription=trans_desc if trans_desc else None,
        )

    return fields


# ---------------------------------------------------------------------------
# Main extraction logic
# ---------------------------------------------------------------------------

def extract_lineage_from_sql(
    sql: str,
    dialect: str,
    namespace: str,
    warehouse: WarehouseType,
    sql_file: Optional[str] = None,
    enable_column_lineage: bool = True,
    ddl_map: Optional[Dict[str, str]] = None,
) -> List[LineageRunEvent]:
    """
    Parse a (pre-processed) SQL string and return a list of LineageRunEvents,
    one per INSERT statement found in the file.

    Args:
        ddl_map: Optional {table_name: DDL_string} map. When provided alongside
                 enable_column_lineage=True, SQLGlot schema injection improves
                 column-to-table attribution for ambiguous column names.
    """
    events: List[LineageRunEvent] = []

    try:
        # Historical StarRocks jobs may use MySQL-compatible expressions.
        # The compatibility fallback is centralized in core.sql_dialect and is
        # enabled only when the primary dialect is StarRocks.
        statements = parse_sql(
            sql,
            dialect=dialect,
            error_level=sqlglot.ErrorLevel.RAISE,
            allow_compatibility_fallback=dialect == PARSE_DIALECT,
            allow_tolerant_fallback=True,
        )
    except Exception as exc:
        logger.warning("SQLGlot parse error with configured dialect policy (%s): %s", dialect, exc)
        return events

    for stmt in statements:
        if stmt is None:
            continue

        # Only process INSERT statements
        if not isinstance(stmt, exp.Insert):
            continue

        target = _extract_insert_target(stmt)
        if not target:
            continue

        source_tables = _collect_source_tables(stmt, target)

        # Collect CTE names for filtering
        cte_names: Set[str] = {
            cte.alias.lower()
            for cte in stmt.find_all(exp.CTE)
            if cte.alias
        }

        # Build column-level lineage for the target
        col_lineage_fields: Dict[str, ColumnLineageField] = {}
        if enable_column_lineage:
            try:
                schema_map = _build_schema_from_ddls(ddl_map) if ddl_map else None
                col_lineage_fields = extract_column_lineage(
                    sql, stmt, namespace, cte_names, schema_map=schema_map
                )
            except Exception as exc:
                logger.warning("Column lineage extraction error for %s: %s", target, exc)

        # Determine which source tables each output column depends on
        source_dependency: Dict[str, Set[str]] = {}  # src_table → {output_cols}
        for out_col, field in col_lineage_fields.items():
            for ref in field.inputFields:
                source_dependency.setdefault(ref.name, set()).add(out_col)

        # Build input datasets
        inputs: List[Dataset] = []
        for src in sorted(source_tables):
            # Build per-source column lineage facet
            src_col_fields: Dict[str, ColumnLineageField] = {}
            for out_col, field in col_lineage_fields.items():
                src_refs = [r for r in field.inputFields if r.name == src]
                if src_refs:
                    src_col_fields[out_col] = ColumnLineageField(
                        inputFields=src_refs,
                        transformationType=field.transformationType,
                        transformationDescription=field.transformationDescription,
                    )

            col_facet = ColumnLineageDatasetFacet(fields=src_col_fields) if src_col_fields else None
            inputs.append(_make_dataset(src, namespace, warehouse, col_facet))

        # Build output dataset with full column lineage
        output_col_facet = (
            ColumnLineageDatasetFacet(fields=col_lineage_fields)
            if col_lineage_fields
            else None
        )
        outputs = [_make_dataset(target, namespace, warehouse, output_col_facet)]

        event = LineageRunEvent(
            eventType=EventType.COMPLETE,
            run=Run(runId=str(uuid4())),
            job=Job(
                namespace=namespace,
                name=target,
                facets=JobFacets(
                    sql=sql[:4000],
                    sql_file=sql_file,
                ),
            ),
            inputs=inputs,
            outputs=outputs,
        )
        events.append(event)

    return events


# ---------------------------------------------------------------------------
# File-level entry point
# ---------------------------------------------------------------------------

def extract_lineage_from_file(
    file_path: str,
    enable_column_lineage: bool = True,
) -> SqlFileLineageResult:
    """
    Read a SQL file, pre-process it, extract lineage, return SqlFileLineageResult.
    """
    result = SqlFileLineageResult(
        file_path=file_path,
        warehouse_type=WarehouseType.UNKNOWN,
    )

    try:
        raw_sql = Path(file_path).read_text(encoding="utf-8", errors="replace")
    except Exception as exc:
        result.errors.append(f"Cannot read file: {exc}")
        return result

    dialect, warehouse = detect_dialect(file_path)
    result.warehouse_type = warehouse

    namespace = NAMESPACE_STARROCKS if dialect == EXECUTION_DIALECT else NAMESPACE_SPARK

    processed_sql = preprocess_sql(raw_sql)
    result.raw_sql = processed_sql

    events = extract_lineage_from_sql(
        sql=processed_sql,
        dialect=dialect,
        namespace=namespace,
        warehouse=warehouse,
        sql_file=file_path,
        enable_column_lineage=enable_column_lineage,
    )

    result.events = events
    return result


# ---------------------------------------------------------------------------
# Directory batch scan
# ---------------------------------------------------------------------------

def _iter_sql_files(root_dir: str) -> Generator[str, None, None]:
    """Recursively yield .sql file paths under root_dir."""
    for dirpath, _, filenames in os.walk(root_dir):
        for filename in filenames:
            if filename.endswith(".sql"):
                yield os.path.join(dirpath, filename)


def extract_lineage_from_directory(
    directory: str,
    enable_column_lineage: bool = True,
) -> BatchLineageResult:
    """
    Scan all .sql files under `directory` and extract lineage for each.
    Returns a BatchLineageResult aggregating all findings.
    """
    batch = BatchLineageResult()

    for sql_file in sorted(_iter_sql_files(directory)):
        batch.scanned_files += 1
        file_result = extract_lineage_from_file(sql_file, enable_column_lineage)

        if file_result.errors:
            batch.failed_files += 1
        else:
            batch.success_files += 1

        batch.total_events += len(file_result.events)
        batch.results.append(file_result)

    return batch


# ---------------------------------------------------------------------------
# Cached directory scan (TTL = 5 minutes)
# ---------------------------------------------------------------------------

_lineage_cache: Dict[str, tuple] = {}   # dir → (timestamp, BatchLineageResult)
_CACHE_TTL_SEC = 300


def extract_lineage_from_directory_cached(
    directory: str,
    enable_column_lineage: bool = False,
    ttl_sec: int = _CACHE_TTL_SEC,
) -> BatchLineageResult:
    """
    TTL-cached wrapper around extract_lineage_from_directory.

    大型仓库可能有数百个 SQL 文件，全量重解析耗时数秒甚至更长。
    本函数在 ttl_sec 内命中缓存时直接返回上次结果，避免重复解析。

    Args:
        directory:            待扫描的 SQL 目录路径
        enable_column_lineage: 是否提取列级血缘（默认关闭，性能更好）
        ttl_sec:              缓存有效期（秒），默认 300s（5 分钟）

    Returns:
        BatchLineageResult
    """
    now = time.monotonic()
    cached = _lineage_cache.get(directory)
    if cached is not None:
        ts, result = cached
        if (now - ts) < ttl_sec:
            logger.debug("lineage cache hit for %s (age=%.1fs)", directory, now - ts)
            return result

    logger.info("lineage cache miss — scanning directory: %s", directory)
    result = extract_lineage_from_directory(directory, enable_column_lineage)
    _lineage_cache[directory] = (now, result)
    return result


def invalidate_lineage_cache(directory: Optional[str] = None) -> None:
    """
    手动清除血缘缓存。
    directory=None 时清除所有缓存（例如 SQL 文件更新后调用）。
    """
    if directory is None:
        _lineage_cache.clear()
        logger.info("lineage cache cleared (all directories)")
    else:
        _lineage_cache.pop(directory, None)
        logger.info("lineage cache cleared for %s", directory)


# ---------------------------------------------------------------------------
# Cycle detection helpers (防止 G6/Dagre 布局因环路陷入死循环)
# ---------------------------------------------------------------------------

def _has_cycle(node_list: List[G6Node], edge_list: List[G6Edge]) -> bool:
    """DFS cycle detection, O(V+E). Returns True if any cycle is found."""
    adj: Dict[str, List[str]] = {n.id: [] for n in node_list}
    for e in edge_list:
        adj.setdefault(e.source, []).append(e.target)

    WHITE, GRAY, BLACK = 0, 1, 2
    color: Dict[str, int] = {n.id: WHITE for n in node_list}

    def dfs(v: str) -> bool:
        color[v] = GRAY
        for u in adj.get(v, []):
            if color.get(u, WHITE) == GRAY:
                return True
            if color.get(u, WHITE) == WHITE and dfs(u):
                return True
        color[v] = BLACK
        return False

    return any(dfs(n.id) for n in node_list if color.get(n.id, WHITE) == WHITE)


def _remove_back_edges(
    node_list: List[G6Node],
    edge_list: List[G6Edge],
) -> List[G6Edge]:
    """
    Remove back edges (edges that create cycles) using DFS coloring.
    Returns a new edge list with all back edges removed.
    """
    adj: Dict[str, List[str]] = {n.id: [] for n in node_list}
    for e in edge_list:
        adj.setdefault(e.source, []).append(e.target)

    WHITE, GRAY, BLACK = 0, 1, 2
    color: Dict[str, int] = {n.id: WHITE for n in node_list}
    back_edge_pairs: Set[Tuple[str, str]] = set()

    def dfs(v: str) -> None:
        color[v] = GRAY
        for u in adj.get(v, []):
            c = color.get(u, WHITE)
            if c == GRAY:
                back_edge_pairs.add((v, u))
            elif c == WHITE:
                dfs(u)
        color[v] = BLACK

    for n in node_list:
        if color.get(n.id, WHITE) == WHITE:
            dfs(n.id)

    return [e for e in edge_list if (e.source, e.target) not in back_edge_pairs]


# ---------------------------------------------------------------------------
# G6 graph conversion
# ---------------------------------------------------------------------------

def lineage_events_to_g6(
    events: List[LineageRunEvent],
    include_columns: bool = False,
) -> G6LineageGraph:
    """
    Convert a list of LineageRunEvents into AntV G6 graph data.

    Table-level mode (default): nodes = tables, edges = table→table dependencies.
    Column-level mode: additionally adds column nodes below each table node.
    """
    nodes: Dict[str, G6Node] = {}
    edges: Dict[Tuple[str, str], G6Edge] = {}

    def ensure_table_node(ds: Dataset) -> str:
        node_id = f"{ds.namespace}:{ds.name}"
        if node_id not in nodes:
            nodes[node_id] = G6Node(
                id=node_id,
                label=ds.name,
                layer=ds.layer.value,
                warehouse=ds.warehouse.value,
                node_type="table",
                schema_name=ds.name.split(".")[0] if "." in ds.name else None,
                table_name=ds.name.split(".")[-1],
            )
        return node_id

    target_table: Optional[str] = None

    for event in events:
        out_ids = [ensure_table_node(ds) for ds in event.outputs]
        inp_ids = [ensure_table_node(ds) for ds in event.inputs]

        if out_ids:
            target_table = event.outputs[0].name

        for inp_id in inp_ids:
            for out_id in out_ids:
                edge_key = (inp_id, out_id)
                if edge_key not in edges:
                    edges[edge_key] = G6Edge(
                        source=inp_id,
                        target=out_id,
                        edge_type="table",
                    )

        if include_columns:
            for out_ds in event.outputs:
                if not out_ds.facets.columnLineage:
                    continue
                out_tbl_id = f"{out_ds.namespace}:{out_ds.name}"
                for col_name, field in out_ds.facets.columnLineage.fields.items():
                    out_col_id = f"{out_tbl_id}::{col_name}"
                    nodes[out_col_id] = G6Node(
                        id=out_col_id,
                        label=col_name,
                        layer=out_ds.layer.value,
                        warehouse=out_ds.warehouse.value,
                        node_type="column",
                        schema_name=out_ds.name.split(".")[0] if "." in out_ds.name else None,
                        table_name=out_ds.name.split(".")[-1],
                        column_name=col_name,
                    )
                    # table → column edge
                    col_edge_key = (out_tbl_id, out_col_id)
                    edges[col_edge_key] = G6Edge(
                        source=out_tbl_id,
                        target=out_col_id,
                        edge_type="column",
                    )
                    for ref in field.inputFields:
                        src_col_id = f"{ref.namespace}:{ref.name}::{ref.field}"
                        if src_col_id not in nodes:
                            nodes[src_col_id] = G6Node(
                                id=src_col_id,
                                label=ref.field,
                                layer=_infer_layer(ref.name).value,
                                warehouse=out_ds.warehouse.value,
                                node_type="column",
                                schema_name=ref.name.split(".")[0] if "." in ref.name else None,
                                table_name=ref.name.split(".")[-1],
                                column_name=ref.field,
                            )
                        ref_edge_key = (src_col_id, out_col_id)
                        edges[ref_edge_key] = G6Edge(
                            source=src_col_id,
                            target=out_col_id,
                            edge_type="column",
                            transformation=field.transformationType,
                        )

    node_list = list(nodes.values())
    edge_list = list(edges.values())

    # Guard: detect and remove back edges to prevent Dagre layout infinite loops
    if _has_cycle(node_list, edge_list):
        logger.warning(
            "Cycle detected in lineage graph (%d nodes, %d edges) — removing back edges",
            len(node_list), len(edge_list),
        )
        edge_list = _remove_back_edges(node_list, edge_list)

    return G6LineageGraph(
        nodes=node_list,
        edges=edge_list,
        target_table=target_table,
    )


def file_lineage_to_g6(
    file_path: str,
    include_columns: bool = False,
) -> G6LineageGraph:
    """Convenience wrapper: file → G6 graph."""
    result = extract_lineage_from_file(file_path)
    return lineage_events_to_g6(result.events, include_columns=include_columns)


# ---------------------------------------------------------------------------
# SELECT 语句血缘提取（NL2SQL 专用）
# ---------------------------------------------------------------------------

def extract_select_lineage(
    sql: str,
    namespace: str,
    warehouse: WarehouseType,
) -> Optional[LineageRunEvent]:
    """
    为 NL2SQL 生成的 SELECT 语句构建"查询血缘"事件。

    逻辑：将所有 FROM/JOIN 来源表作为 inputs，
          以虚拟节点 "query_result" 作为 output。

    与 extract_lineage_from_sql 不同：
      - 不要求 INSERT 语句（NL2SQL 生成的是纯 SELECT）
      - 只做表级血缘，不做列级（性能优先）
    """
    try:
        stmts = parse_sql(sql, error_level=sqlglot.ErrorLevel.RAISE)
    except Exception:
        return None

    select_stmt = next((s for s in stmts if isinstance(s, exp.Select)), None)
    if not select_stmt:
        return None

    # 收集来源表（排除 CTE 名称）
    cte_names: Set[str] = {
        c.alias.lower() for c in select_stmt.find_all(exp.CTE) if c.alias
    }
    source_tables: Set[str] = set()
    for tbl in select_stmt.find_all(exp.Table):
        full = _table_full_name(tbl)
        if full and full.lower() not in cte_names:
            source_tables.add(full)

    if not source_tables:
        return None

    inputs = [_make_dataset(src, namespace, warehouse) for src in sorted(source_tables)]
    outputs = [_make_dataset("query_result", namespace, warehouse)]

    return LineageRunEvent(
        eventType=EventType.COMPLETE,
        run=Run(runId=str(uuid4())),
        job=Job(
            namespace=namespace,
            name="query_result",
            facets=JobFacets(sql=sql[:4000]),
        ),
        inputs=inputs,
        outputs=outputs,
    )


# ---------------------------------------------------------------------------
# Manual Lineage Patches → LineageRunEvents (VI-patch)
# ---------------------------------------------------------------------------

def patches_to_lineage_events(
    patches: List[ManualLineagePatch],
) -> List[LineageRunEvent]:
    """
    将手动血缘补丁列表转换为标准 LineageRunEvent，与自动解析结果统一合并。
    只处理 active=True 的补丁。
    补丁产生的边在 G6 中使用 edge_type="manual" 以虚线样式区分。
    """
    events: List[LineageRunEvent] = []
    for patch in patches:
        if not patch.active:
            continue
        events.append(LineageRunEvent(
            eventType=EventType.COMPLETE,
            run=Run(runId=str(uuid4())),
            job=Job(
                namespace="manual",
                name=patch.target_table,
                facets=JobFacets(sql=None, sql_file=None),
            ),
            inputs=[_make_dataset(patch.source_table, "manual", WarehouseType.UNKNOWN)],
            outputs=[_make_dataset(patch.target_table, "manual", WarehouseType.UNKNOWN)],
        ))
    return events
