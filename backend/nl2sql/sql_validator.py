from __future__ import annotations

import re

import sqlglot
import sqlglot.expressions as exp

from backend.context.metadata_repository import MetadataRepository
from backend.services.sql_safety import extract_table_names, is_readonly_sql

from .schemas import SQLValidationResult, ValidationIssue


class SQLValidator:
    """Offline validation: parse (L0), safety/schema (L1), columns/cost rules (L2)."""

    def __init__(self, metadata: MetadataRepository | None = None) -> None:
        self.metadata = metadata or MetadataRepository()

    def validate(self, sql: str) -> SQLValidationResult:
        issues: list[ValidationIssue] = []
        try:
            statements = sqlglot.parse(sql, dialect="mysql", error_level=sqlglot.ErrorLevel.RAISE)
        except Exception as exc:
            return SQLValidationResult(valid=False, level="L0", issues=[
                ValidationIssue(level="error", code="parse_error", message=str(exc)[:240])
            ])
        if len(statements) != 1 or not statements[0]:
            issues.append(ValidationIssue(level="error", code="statement_count", message="只允许一条 SQL"))
        if not is_readonly_sql(sql, dialect="mysql"):
            issues.append(ValidationIssue(level="error", code="not_readonly", message="只允许只读查询"))
        tables = extract_table_names(sql, dialect="mysql")
        table_contexts = {name.lower(): self.metadata.get(name) for name in tables}
        for name, table in table_contexts.items():
            if not table:
                issues.append(ValidationIssue(level="error", code="unknown_table", message=f"离线 Schema 中不存在表 {name}"))
        if any(issue.level == "error" for issue in issues):
            return SQLValidationResult(valid=False, level="L1", tables=tables, issues=issues)

        statement = statements[0]
        aliases: dict[str, str] = {}
        for table_expr in statement.find_all(exp.Table):
            full = f"{table_expr.db}.{table_expr.name}" if table_expr.db else table_expr.name
            aliases[(table_expr.alias or table_expr.name).lower()] = full.lower()
        known_columns = {
            name: {column["column_name"].lower() for column in table.columns}
            for name, table in table_contexts.items() if table
        }
        for column in statement.find_all(exp.Column):
            if column.name == "*":
                continue
            qualifier = (column.table or "").lower()
            if qualifier and qualifier in aliases:
                table_name = aliases[qualifier]
                if table_name in known_columns and column.name.lower() not in known_columns[table_name]:
                    issues.append(ValidationIssue(
                        level="error", code="unknown_column",
                        message=f"{table_name} 不存在字段 {column.name}",
                    ))
            elif len(known_columns) == 1 and column.name.lower() not in next(iter(known_columns.values())):
                # Output aliases used by ORDER BY/GROUP BY are valid even when absent from the source table.
                output_aliases = {expr.alias.lower() for expr in statement.expressions if expr.alias}
                if column.name.lower() not in output_aliases:
                    issues.append(ValidationIssue(level="error", code="unknown_column", message=f"字段不存在：{column.name}"))

        if any(isinstance(join, exp.Join) and not join.args.get("on") and not join.args.get("using")
               for join in statement.find_all(exp.Join)):
            issues.append(ValidationIssue(level="error", code="cartesian_join", message="JOIN 缺少关联条件"))
        if tables and not statement.find(exp.Limit):
            issues.append(ValidationIssue(level="warning", code="missing_limit", message="建议增加 LIMIT"))
        large_layers = any(name.lower().startswith(("dwd.", "dwm.", "dws.", "ads.")) for name in tables)
        has_time_filter = bool(re.search(r"(?i)\b(?:dt|date|event_date)\b\s*(?:=|>|<|between|in)", sql))
        if large_layers and not has_time_filter:
            issues.append(ValidationIssue(level="warning", code="missing_time_filter", message="数仓表查询缺少明确时间过滤"))
        return SQLValidationResult(
            valid=not any(issue.level == "error" for issue in issues),
            level="L2", tables=tables, issues=issues,
        )
