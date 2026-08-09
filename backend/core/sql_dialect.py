"""Central SQL dialect policy for DataPilot.

StarRocks is the only execution engine. SQLGlot 29.0.1 has a native
``starrocks`` dialect, so it is always the primary parser and renderer.

Some historical StarRocks SQL in the warehouse uses MySQL-compatible syntax
that the native SQLGlot StarRocks parser may reject. ``mysql`` therefore
remains a parse-only compatibility fallback. It must never be interpreted as
the execution engine.
"""
from __future__ import annotations

from typing import Any

import sqlglot


PARSE_DIALECT = "starrocks"
PARSE_FALLBACK_DIALECT = "mysql"
EXECUTION_DIALECT = "starrocks"
RENDER_DIALECT = EXECUTION_DIALECT
SPARK_DIALECT = "spark"


def parse_sql(
    sql: str,
    *,
    dialect: str = PARSE_DIALECT,
    error_level: Any = sqlglot.ErrorLevel.RAISE,
    allow_compatibility_fallback: bool = True,
    allow_tolerant_fallback: bool = False,
) -> list[sqlglot.Expression]:
    """Parse SQL with the central StarRocks-first compatibility policy.

    ``allow_tolerant_fallback`` is reserved for best-effort metadata extraction
    such as historical lineage scanning. Execution safety and validation must
    keep it disabled so partially parsed SQL can never be approved.
    """
    try:
        return sqlglot.parse(sql, read=dialect, error_level=error_level)
    except Exception as primary_error:
        if allow_compatibility_fallback and dialect == PARSE_DIALECT:
            try:
                return sqlglot.parse(
                    sql, read=PARSE_FALLBACK_DIALECT, error_level=error_level,
                )
            except Exception:
                pass
        if allow_tolerant_fallback:
            return sqlglot.parse(
                sql, read=dialect, error_level=sqlglot.ErrorLevel.IGNORE,
            )
        raise primary_error


def parse_one_sql(
    sql: str,
    *,
    dialect: str = PARSE_DIALECT,
    error_level: Any = sqlglot.ErrorLevel.RAISE,
    allow_compatibility_fallback: bool = True,
    allow_tolerant_fallback: bool = False,
) -> sqlglot.Expression:
    statements = parse_sql(
        sql,
        dialect=dialect,
        error_level=error_level,
        allow_compatibility_fallback=allow_compatibility_fallback,
        allow_tolerant_fallback=allow_tolerant_fallback,
    )
    if len(statements) != 1 or statements[0] is None:
        raise ValueError("Expected exactly one SQL statement")
    return statements[0]
