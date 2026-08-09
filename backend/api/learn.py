"""
SQL dialect conversion API — powered by sqlglot.
"""
from __future__ import annotations

from fastapi import APIRouter, Depends
from backend.api.auth import get_current_user
from pydantic import BaseModel, Field

import sqlglot
from sqlglot.errors import SqlglotError

from backend.config import get_settings
from backend.core.sql_dialect import (
    EXECUTION_DIALECT,
    PARSE_FALLBACK_DIALECT,
    RENDER_DIALECT,
    parse_sql,
)
from backend.db.starrocks import get_starrocks
from backend.services.sql_converter import convert_sql_text, sql_for_explain

router = APIRouter(
    prefix="/api/learn", tags=["learn"], dependencies=[Depends(get_current_user)]
)

# Dialects shown in the UI (label → sqlglot key)
DIALECTS: list[dict] = [
    {"key": "hive",        "label": "Hive"},
    {"key": "spark",       "label": "Spark SQL"},
    {"key": EXECUTION_DIALECT, "label": "StarRocks"},
    {"key": "doris",       "label": "Doris"},
    {"key": "clickhouse",  "label": "ClickHouse"},
    {"key": "bigquery",    "label": "BigQuery"},
    {"key": "snowflake",   "label": "Snowflake"},
    {"key": "trino",       "label": "Trino"},
    {"key": "presto",      "label": "Presto"},
    {"key": PARSE_FALLBACK_DIALECT, "label": "MySQL"},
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
    validation_report: dict | None = None


class ValidateRequest(BaseModel):
    sql: str
    dialect: str


class ValidateResponse(BaseModel):
    valid: bool
    errors: list[str]
    level: str = "static"
    warnings: list[str] = Field(default_factory=list)


@router.get("/dialects")
def get_dialects():
    return {"dialects": DIALECTS}


@router.post("/convert", response_model=ConvertResponse)
async def convert_sql(req: ConvertRequest):
    if req.from_dialect not in VALID_KEYS:
        return ConvertResponse(result="", warnings=[], error=f"不支持的源方言: {req.from_dialect}")
    if req.to_dialect not in VALID_KEYS:
        return ConvertResponse(result="", warnings=[], error=f"不支持的目标方言: {req.to_dialect}")
    if not req.sql.strip():
        return ConvertResponse(result="", warnings=[])

    result, warnings, report = convert_sql_text(
        req.sql, req.from_dialect, req.to_dialect
    )
    if report.source_parse != "passed":
        message = report.manual_review[0] if report.manual_review else "源 SQL 严格解析失败"
        return ConvertResponse(
            result="", warnings=warnings, error=message,
            validation_report=report.as_dict(),
        )

    settings = get_settings()
    can_explain = (
        req.to_dialect == EXECUTION_DIALECT
        and not settings.starrocks_offline_mode
        and report.target_parse == "passed"
        and not report.residual_syntax
        and not report.manual_review
    )
    if can_explain:
        ok, explain_error, explain_warnings = await _explain_statements(result)
        report.execution_check = "passed" if ok else "failed"
        report.execution_message = "StarRocks EXPLAIN 通过" if ok else explain_error
        warnings.extend(explain_warnings)
        if not ok:
            warnings.append(f"StarRocks EXPLAIN 失败: {explain_error}")
    elif req.to_dialect == EXECUTION_DIALECT and settings.starrocks_offline_mode:
        report.execution_check = "offline"
        report.execution_message = "当前为离线模式，未连接 StarRocks，无法保证 SQL 可运行"
        warnings.append(report.execution_message)
    elif report.manual_review:
        report.execution_check = "blocked"
        report.execution_message = "存在需要人工确认的转换，未执行 EXPLAIN"

    return ConvertResponse(
        result=result, warnings=list(dict.fromkeys(warnings)),
        validation_report=report.as_dict(),
    )


@router.post("/validate", response_model=ValidateResponse)
async def validate_sql(req: ValidateRequest):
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
    if errors:
        return ValidateResponse(valid=False, errors=errors, level="static")

    settings = get_settings()
    if req.dialect == EXECUTION_DIALECT and not settings.starrocks_offline_mode:
        ok, explain_error, explain_warnings = await _explain_statements(req.sql)
        return ValidateResponse(
            valid=ok,
            errors=[] if ok else [explain_error],
            warnings=explain_warnings,
            level="explain",
        )
    return ValidateResponse(
        valid=True,
        errors=[],
        warnings=["仅完成静态解析，未连接目标数据库验证"],
        level="static",
    )


async def _explain_statements(sql: str) -> tuple[bool, str, list[str]]:
    """EXPLAIN every statement separately and stop at the first rejection."""
    statements = parse_sql(sql, error_level=sqlglot.ErrorLevel.RAISE)
    warnings: list[str] = []
    for index, statement in enumerate((item for item in statements if item), start=1):
        ok, error, statement_warnings = await get_starrocks().explain_query(
            sql_for_explain(statement.sql(dialect=RENDER_DIALECT))
        )
        warnings.extend(statement_warnings)
        if not ok:
            return False, f"第 {index} 条 SQL：{error}", warnings
    return True, "", warnings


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
