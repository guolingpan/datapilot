from __future__ import annotations

import re

import sqlglot.expressions as exp

from backend.context.schemas import DataContext
from backend.core.sql_dialect import parse_one_sql
from backend.services.sql_safety import extract_table_names


def ratio(passed: int, total: int) -> float:
    return round(passed / total, 4) if total else 0.0


def optional_ratio(passed: int, total: int) -> float | None:
    return ratio(passed, total) if total else None


def normalize_tables(sql: str) -> set[str]:
    return {name.lower() for name in extract_table_names(sql)}


def extract_group_dimensions(sql: str) -> set[str]:
    statement = parse_one_sql(sql)
    dimensions: set[str] = set()
    for group in statement.find_all(exp.Group):
        for expression in group.expressions:
            if isinstance(expression, exp.Column):
                dimensions.add(expression.name.lower())
            else:
                dimensions.update(column.name.lower() for column in expression.find_all(exp.Column))
    return dimensions


def extract_join_relationships(sql: str) -> list[dict[str, object]]:
    """Extract joined table pairs and same-name equality keys from SQL AST."""
    try:
        statement = parse_one_sql(sql)
    except Exception:
        return []
    aliases: dict[str, str] = {}
    ordered_tables: list[str] = []
    for table in statement.find_all(exp.Table):
        full = (f"{table.db}.{table.name}" if table.db else table.name).lower()
        aliases[(table.alias_or_name or table.name).lower()] = full
        if full not in ordered_tables:
            ordered_tables.append(full)
    relationships: list[dict[str, object]] = []
    for join in statement.find_all(exp.Join):
        right_expr = join.this
        right_tables = list(right_expr.find_all(exp.Table))
        if isinstance(right_expr, exp.Table):
            right_tables.insert(0, right_expr)
        if not right_tables:
            continue
        keys: set[str] = set()
        if on_expr := join.args.get("on"):
            for equality in on_expr.find_all(exp.EQ):
                if (
                    isinstance(equality.left, exp.Column)
                    and isinstance(equality.right, exp.Column)
                    and equality.left.name.lower() == equality.right.name.lower()
                ):
                    keys.add(equality.left.name.lower())
        for right_table in dict.fromkeys(right_tables):
            right = aliases.get(
                (right_table.alias_or_name or right_table.name).lower(),
                (f"{right_table.db}.{right_table.name}" if right_table.db else right_table.name).lower(),
            )
            relationships.append({
                "left_tables": [name for name in ordered_tables if name != right],
                "right_table": right,
                "join_keys": keys,
            })
    return relationships


def matches_required_relationships(sql: str, required: tuple[dict[str, object], ...]) -> bool:
    actual = extract_join_relationships(sql)
    for expectation in required:
        left = str(expectation.get("left_table", "")).lower()
        right = str(expectation.get("right_table", "")).lower()
        keys = {str(key).lower() for key in expectation.get("join_keys", [])}
        if not any(
            (
                right == item["right_table"] and left in item["left_tables"]
                or left == item["right_table"] and right in item["left_tables"]
            )
            and keys <= item["join_keys"]
            for item in actual
        ):
            return False
    return True


def expected_metric_signature(
    context: DataContext, expected_metrics: set[str],
) -> tuple[set[str], set[str]]:
    columns: set[str] = set()
    functions: set[str] = set()
    for metric in context.metrics:
        if metric.metric_key in expected_metrics:
            columns.update(column.lower() for column in metric.measure_columns)
            functions.update(
                name.lower() for name in re.findall(r"([a-zA-Z_][a-zA-Z0-9_]*)\s*\(", metric.formula)
            )
    return columns, functions


def sql_contains_identifiers(sql: str, identifiers: set[str]) -> bool:
    lowered = sql.lower()
    return bool(identifiers) and all(
        re.search(rf"(?<![a-z0-9_])`?{re.escape(identifier)}`?(?![a-z0-9_])", lowered)
        for identifier in identifiers
    )


def sql_matches_metric_signature(sql: str, columns: set[str], functions: set[str]) -> bool:
    lowered = sql.lower()
    return sql_contains_identifiers(sql, columns) and all(
        re.search(rf"(?<![a-z0-9_]){re.escape(function)}\s*\(", lowered)
        for function in functions
    )
