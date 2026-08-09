from unittest.mock import patch

import sqlglot
import sqlglot.expressions as exp

from backend.core.sql_dialect import (
    EXECUTION_DIALECT,
    PARSE_DIALECT,
    PARSE_FALLBACK_DIALECT,
    RENDER_DIALECT,
    parse_sql,
)
from backend.services.sql_safety import extract_table_names, is_readonly_sql


def test_datapilot_dialect_policy_is_starrocks_first():
    assert PARSE_DIALECT == "starrocks"
    assert EXECUTION_DIALECT == "starrocks"
    assert RENDER_DIALECT == "starrocks"
    assert PARSE_FALLBACK_DIALECT == "mysql"


def test_starrocks_bitmap_and_date_functions_parse_as_readonly_select():
    sql = (
        "SELECT dt, BITMAP_COUNT(BITMAP_UNION(dau)) AS dau "
        "FROM ads.ads_bs_day_report_v3 "
        "WHERE dt >= DATE_SUB(CURRENT_DATE(), INTERVAL 7 DAY) GROUP BY dt"
    )
    statement = parse_sql(sql)[0]
    assert isinstance(statement, exp.Select)
    assert is_readonly_sql(sql)
    assert extract_table_names(sql) == ["ads.ads_bs_day_report_v3"]


def test_starrocks_json_and_numeric_enum_filter_parse():
    sql = (
        "SELECT GET_JSON_STRING(payload, '$.name') AS name "
        "FROM dwd.event_log WHERE platform IN (1, 2)"
    )
    statement = parse_sql(sql)[0]
    assert isinstance(statement, exp.Select)
    assert statement.find(exp.In) is not None


def test_starrocks_window_query_and_qualified_identifiers_parse():
    sql = (
        "SELECT user_id, ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY dt DESC) AS rn "
        "FROM `dwm`.`dwm_user_active_1d` WHERE dt BETWEEN '2026-08-01' AND '2026-08-07'"
    )
    statement = parse_sql(sql)[0]
    assert isinstance(statement, exp.Select)
    assert extract_table_names(sql) == ["dwm.dwm_user_active_1d"]


def test_mysql_compatibility_is_only_used_after_starrocks_parse_failure():
    parsed = [exp.select("1")]
    with patch("backend.core.sql_dialect.sqlglot.parse") as mocked:
        mocked.side_effect = [sqlglot.errors.ParseError("starrocks failed"), parsed]
        assert parse_sql("SELECT 1") == parsed
    assert mocked.call_args_list[0].kwargs["read"] == PARSE_DIALECT
    assert mocked.call_args_list[1].kwargs["read"] == PARSE_FALLBACK_DIALECT


def test_tolerant_parse_is_opt_in_and_runs_after_strict_dialects_fail():
    parsed = [exp.select("1")]
    with patch("backend.core.sql_dialect.sqlglot.parse") as mocked:
        mocked.side_effect = [
            sqlglot.errors.ParseError("starrocks failed"),
            sqlglot.errors.ParseError("mysql failed"),
            parsed,
        ]
        assert parse_sql("SELECT 1", allow_tolerant_fallback=True) == parsed
    assert mocked.call_args_list[2].kwargs["read"] == PARSE_DIALECT
    assert mocked.call_args_list[2].kwargs["error_level"] == sqlglot.ErrorLevel.IGNORE
