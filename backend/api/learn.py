"""
SQL dialect conversion API — powered by sqlglot.
"""
from __future__ import annotations

from fastapi import APIRouter
from pydantic import BaseModel

import sqlglot
from sqlglot.errors import SqlglotError

router = APIRouter(prefix="/api/learn", tags=["learn"])

# Dialects shown in the UI (label → sqlglot key)
DIALECTS: list[dict] = [
    {"key": "hive",        "label": "Hive"},
    {"key": "spark",       "label": "Spark SQL"},
    {"key": "starrocks",   "label": "StarRocks"},
    {"key": "doris",       "label": "Doris"},
    {"key": "clickhouse",  "label": "ClickHouse"},
    {"key": "bigquery",    "label": "BigQuery"},
    {"key": "snowflake",   "label": "Snowflake"},
    {"key": "trino",       "label": "Trino"},
    {"key": "presto",      "label": "Presto"},
    {"key": "mysql",       "label": "MySQL"},
    {"key": "postgres",    "label": "PostgreSQL"},
    {"key": "redshift",    "label": "Redshift"},
]

VALID_KEYS = {d["key"] for d in DIALECTS}


class ConvertRequest(BaseModel):
    sql: str
    from_dialect: str
    to_dialect: str


class ConvertResponse(BaseModel):
    result: str
    warnings: list[str]
    error: str | None = None


class ValidateRequest(BaseModel):
    sql: str
    dialect: str


class ValidateResponse(BaseModel):
    valid: bool
    errors: list[str]


@router.get("/dialects")
def get_dialects():
    return {"dialects": DIALECTS}


@router.post("/convert", response_model=ConvertResponse)
def convert_sql(req: ConvertRequest):
    if req.from_dialect not in VALID_KEYS:
        return ConvertResponse(result="", warnings=[], error=f"不支持的源方言: {req.from_dialect}")
    if req.to_dialect not in VALID_KEYS:
        return ConvertResponse(result="", warnings=[], error=f"不支持的目标方言: {req.to_dialect}")
    if not req.sql.strip():
        return ConvertResponse(result="", warnings=[])

    warnings: list[str] = []

    try:
        expressions = sqlglot.parse(req.sql, read=req.from_dialect, error_level=sqlglot.ErrorLevel.WARN)
    except SqlglotError as e:
        return ConvertResponse(result="", warnings=[], error=f"SQL 解析失败: {e}")

    output_parts: list[str] = []
    for expr in expressions:
        if expr is None:
            continue
        try:
            out = expr.sql(dialect=req.to_dialect, pretty=True)
            output_parts.append(out)
        except SqlglotError as e:
            warnings.append(f"某条语句转换失败: {e}")

    result = ";\n\n".join(output_parts)
    if output_parts and not result.endswith(";"):
        result += ";"

    # Collect unsupported function warnings
    if not result.strip() and not warnings:
        warnings.append("转换结果为空，可能存在不支持的语法")

    return ConvertResponse(result=result, warnings=warnings)


@router.post("/validate", response_model=ValidateResponse)
def validate_sql(req: ValidateRequest):
    if req.dialect not in VALID_KEYS:
        return ValidateResponse(valid=False, errors=[f"不支持的方言: {req.dialect}"])
    if not req.sql.strip():
        return ValidateResponse(valid=False, errors=["SQL 为空"])
    errors: list[str] = []
    try:
        expressions = sqlglot.parse(req.sql, read=req.dialect, error_level=sqlglot.ErrorLevel.RAISE)
        if not any(e for e in expressions if e is not None):
            errors.append("SQL 为空或无法识别任何语句")
    except sqlglot.errors.ParseError as e:
        for err in e.errors:
            desc = err.get("description") or str(e)
            line = err.get("line")
            col  = err.get("col")
            loc  = f" (第 {line} 行，第 {col} 列)" if line else ""
            errors.append(f"{desc}{loc}")
    except SqlglotError as e:
        errors.append(str(e))
    return ValidateResponse(valid=len(errors) == 0, errors=errors)


@router.post("/format")
def format_sql(req: ConvertRequest):
    """Just pretty-print without dialect conversion."""
    if not req.sql.strip():
        return ConvertResponse(result="", warnings=[])
    try:
        result = sqlglot.transpile(
            req.sql, read=req.from_dialect, write=req.from_dialect, pretty=True
        )[0]
        return ConvertResponse(result=result, warnings=[])
    except SqlglotError as e:
        return ConvertResponse(result=req.sql, warnings=[f"格式化失败: {e}"])
