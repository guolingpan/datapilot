"""Reliable SQL dialect conversion with explicit validation levels."""
from __future__ import annotations

import json
import re
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import sqlglot
from sqlglot import exp
from sqlglot.errors import SqlglotError

from backend.core.sql_dialect import EXECUTION_DIALECT, RENDER_DIALECT

SOURCE_RESIDUALS: dict[str, tuple[str, ...]] = {
    "clickhouse": (
        "TODATE", "TODATETIME", "UNIQEXACT", "SUMIF", "ARRAYJOIN",
        "DICTGET", "JSONEXTRACTSTRING", "PREWHERE", " GLOBAL ", " FINAL",
    ),
    "hive": ("LATERAL VIEW", "DISTRIBUTE BY", "SORT BY", "CLUSTER BY"),
    "spark": ("LATERAL VIEW", "DISTRIBUTE BY", "SORT BY", "CLUSTER BY"),
}


@dataclass
class ConversionReport:
    source_parse: str = "failed"
    target_parse: str = "not_run"
    metadata_check: str = "not_run"
    execution_check: str = "not_run"
    execution_message: str = ""
    applied_rules: list[str] = field(default_factory=list)
    residual_syntax: list[str] = field(default_factory=list)
    missing_tables: list[str] = field(default_factory=list)
    missing_columns: list[str] = field(default_factory=list)
    manual_review: list[str] = field(default_factory=list)

    @property
    def runnable(self) -> bool:
        return self.execution_check == "passed"

    def as_dict(self) -> dict[str, Any]:
        return {**self.__dict__, "runnable": self.runnable}


def convert_sql_text(sql: str, source: str, target: str) -> tuple[str, list[str], ConversionReport]:
    report = ConversionReport()
    warnings: list[str] = []
    try:
        expressions = sqlglot.parse(sql, read=source, error_level=sqlglot.ErrorLevel.RAISE)
        expressions = [item for item in expressions if item is not None]
        if not expressions:
            raise ValueError("未识别到有效 SQL 语句")
        report.source_parse = "passed"
    except (SqlglotError, ValueError) as exc:
        report.manual_review.append(f"源 SQL 严格解析失败: {exc}")
        return "", warnings, report

    converted: list[str] = []
    for statement in expressions:
        if source == "clickhouse" and target in {EXECUTION_DIALECT, "doris"}:
            statement = _rewrite_clickhouse(statement, report)
        converted.append(statement.sql(dialect=target, pretty=True))

    result = ";\n\n".join(converted)
    if result and not result.endswith(";"):
        result += ";"

    upper = f" {result.upper()} "
    report.residual_syntax = sorted({token.strip() for token in SOURCE_RESIDUALS.get(source, ()) if token in upper})
    if report.residual_syntax:
        warnings.append("仍存在源方言语法: " + ", ".join(report.residual_syntax))

    try:
        sqlglot.parse(result, read=target, error_level=sqlglot.ErrorLevel.RAISE)
        report.target_parse = "passed"
    except SqlglotError as exc:
        report.target_parse = "failed"
        warnings.append(f"目标方言严格解析失败: {exc}")

    _validate_local_metadata(result, target, report, warnings)
    return result, warnings, report


def _rewrite_clickhouse(statement: exp.Expression, report: ConversionReport) -> exp.Expression:
    def rewrite(node: exp.Expression) -> exp.Expression:
        name = getattr(node, "name", "")
        lowered = name.lower() if isinstance(name, str) else ""
        args = list(node.expressions)

        if lowered == "todate" and args:
            report.applied_rules.append("toDate → DATE")
            return exp.Date(this=args[0].copy())
        if lowered == "todatetime" and args:
            report.applied_rules.append("toDateTime → CAST AS DATETIME")
            return exp.Cast(this=args[0].copy(), to=exp.DataType.build("DATETIME"))
        if lowered == "tostring" and args:
            report.applied_rules.append("toString → CAST AS VARCHAR")
            return exp.Cast(this=args[0].copy(), to=exp.DataType.build("VARCHAR"))
        if lowered == "uniqexact" and args:
            report.applied_rules.append("uniqExact → COUNT DISTINCT")
            return exp.Count(this=exp.Distinct(expressions=[args[0].copy()]))
        if lowered == "sumif" and len(args) >= 2:
            report.applied_rules.append("sumIf → SUM(IF())")
            return exp.Sum(this=exp.If(this=args[1].copy(), true=args[0].copy(), false=exp.Literal.number(0)))
        if isinstance(node, exp.ApproxDistinct):
            report.applied_rules.append("uniq → APPROX_COUNT_DISTINCT")
            return exp.ApproxDistinct(this=node.this.copy())
        if isinstance(node, exp.JSONExtractScalar):
            report.applied_rules.append("JSONExtractString → GET_JSON_STRING")
            path = node.expression.sql(dialect=RENDER_DIALECT) if node.expression else "'$'"
            return exp.Anonymous(this="GET_JSON_STRING", expressions=[node.this.copy(), sqlglot.parse_one(path)])
        if isinstance(node, exp.Explode):
            report.manual_review.append("arrayJoin/EXPLODE 会改变行数，需要人工确认 LATERAL JOIN 语义")
        return node

    rewritten = statement.transform(rewrite)
    report.applied_rules = list(dict.fromkeys(report.applied_rules))
    report.manual_review = list(dict.fromkeys(report.manual_review))
    return rewritten


def _validate_local_metadata(sql: str, dialect: str, report: ConversionReport, warnings: list[str]) -> None:
    if dialect not in {EXECUTION_DIALECT, "doris"}:
        report.metadata_check = "not_applicable"
        return
    try:
        statements = sqlglot.parse(sql, read=dialect, error_level=sqlglot.ErrorLevel.RAISE)
    except SqlglotError:
        report.metadata_check = "not_run"
        return

    ddl_path = Path(__file__).resolve().parents[1] / "data" / "all_ddls.json"
    try:
        ddl_map = json.loads(ddl_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        report.metadata_check = "unavailable"
        warnings.append("本地 DDL 元数据不可用，未检查表和字段")
        return

    known_full = {name.lower() for name in ddl_map}
    known_short = {name.split(".")[-1].lower() for name in ddl_map}
    tables: set[str] = set()
    table_nodes: list[exp.Table] = []
    for statement in statements:
        cte_names = {cte.alias_or_name.lower() for cte in statement.find_all(exp.CTE)}
        for table in statement.find_all(exp.Table):
            name = table.name
            if name.lower() in cte_names:
                continue
            db = table.db
            full = f"{db}.{name}" if db else name
            tables.add(full)
            table_nodes.append(table)
    report.missing_tables = sorted(
        table for table in tables
        if table.lower() not in known_full and table.split(".")[-1].lower() not in known_short
    )
    if report.missing_tables:
        report.metadata_check = "failed"
        warnings.append("本地元数据未找到表: " + ", ".join(report.missing_tables))
    else:
        _validate_single_table_columns(statements, table_nodes, ddl_map, report)
        if report.missing_columns:
            report.metadata_check = "failed"
            warnings.append("本地元数据未找到字段: " + ", ".join(report.missing_columns))
        else:
            report.metadata_check = "passed"


def _validate_single_table_columns(
    statements: list[exp.Expression],
    table_nodes: list[exp.Table],
    ddl_map: dict[str, str],
    report: ConversionReport,
) -> None:
    """Validate unambiguous columns for the common single-physical-table case."""
    if len(statements) != 1 or len(table_nodes) != 1:
        return
    table = table_nodes[0]
    full = f"{table.db}.{table.name}" if table.db else table.name
    ddl = ddl_map.get(full)
    if not ddl:
        matches = [value for key, value in ddl_map.items() if key.split(".")[-1].lower() == table.name.lower()]
        ddl = matches[0] if len(matches) == 1 else ""
    if not ddl:
        return

    known = {name.lower() for name in re.findall(r"^\s*`([A-Za-z_]\w*)`\s+", ddl, re.MULTILINE)}
    aliases = {alias.alias.lower() for alias in statements[0].find_all(exp.Alias) if alias.alias}
    valid_qualifiers = {value.lower() for value in (table.name, table.alias_or_name) if value}
    missing: set[str] = set()
    for column in statements[0].find_all(exp.Column):
        name = column.name.lower()
        qualifier = column.table.lower()
        if name == "*" or name in aliases:
            continue
        if qualifier and qualifier not in valid_qualifiers:
            continue
        if name not in known:
            missing.add(f"{full}.{column.name}")
    report.missing_columns = sorted(missing)


def sql_for_explain(sql: str) -> str:
    """Replace scheduler variables with harmless literals for parser validation."""
    return re.sub(r"\$\{[^}]+\}", "2026-01-01", sql).rstrip().rstrip(";")
