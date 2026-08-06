"""
Unit Tests — SQL Safety (三层只读防御)

sql_safety 是安全关键模块：所有 LLM 生成的 SQL 发往 StarRocks 前
必须通过此模块校验。测试覆盖：
  1. is_readonly_sql  — Layer 1 多语句 / Layer 2 关键词黑名单 / Layer 3 AST 白名单
  2. extract_table_names — 表名提取（含 CTE 排除、去重、schema 前缀）
  3. inject_limit_if_missing — LIMIT 自动注入
  4. assert_readonly_sql — 非法 SQL 抛 ValueError

Run with:
    python -m pytest backend/tests/test_sql_safety.py -v
"""
from __future__ import annotations

import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", ".."))

from backend.services.sql_safety import (
    assert_readonly_sql,
    extract_table_names,
    inject_limit_if_missing,
    is_readonly_sql,
)


# ---------------------------------------------------------------------------
# 1. is_readonly_sql — 合法只读 SQL 应放行
# ---------------------------------------------------------------------------

class TestReadonlyAccepted:
    def test_simple_select(self):
        assert is_readonly_sql("SELECT * FROM dwm.user_active") is True

    def test_select_with_join_and_where(self):
        sql = """
        SELECT a.user_id, b.order_amt
        FROM dwd.user_info a
        JOIN dws.trade_order_1d b ON a.user_id = b.user_id
        WHERE a.dt = '2026-08-01'
        """
        assert is_readonly_sql(sql) is True

    def test_select_with_cte(self):
        sql = """
        WITH active AS (
            SELECT user_id FROM dwm.user_active WHERE dt = '2026-08-01'
        )
        SELECT COUNT(*) FROM active
        """
        assert is_readonly_sql(sql) is True

    def test_select_with_subquery(self):
        sql = "SELECT * FROM (SELECT user_id FROM ods.user) t"
        assert is_readonly_sql(sql) is True

    def test_select_trailing_semicolon_allowed(self):
        assert is_readonly_sql("SELECT 1;") is True

    def test_show_tables(self):
        assert is_readonly_sql("SHOW TABLES") is True

    def test_show_databases(self):
        assert is_readonly_sql("SHOW DATABASES") is True

    def test_show_create_table_allowed(self):
        # SHOW CREATE TABLE 是只读元数据查询，CREATE 在此语境下放行
        assert is_readonly_sql("SHOW CREATE TABLE dwm.user_active") is True

    def test_desc_table(self):
        assert is_readonly_sql("DESC dwm.user_active") is True

    def test_select_with_limit(self):
        assert is_readonly_sql("SELECT * FROM t LIMIT 10") is True

    def test_semicolon_inside_string_literal_allowed(self):
        # 字符串字面量内的分号不算多语句
        assert is_readonly_sql("SELECT * FROM t WHERE name = 'a;b'") is True

    def test_semicolon_inside_backtick_identifier_allowed(self):
        assert is_readonly_sql("SELECT * FROM `wei;rd` WHERE 1=1") is True

    def test_empty_sql_rejected(self):
        assert is_readonly_sql("") is False
        assert is_readonly_sql("   ") is False
        assert is_readonly_sql(None) is False  # type: ignore[arg-type]


# ---------------------------------------------------------------------------
# 2. is_readonly_sql — Layer 1 多语句注入
# ---------------------------------------------------------------------------

class TestMultiStatementRejected:
    def test_classic_injection(self):
        assert is_readonly_sql("SELECT 1; DROP TABLE users") is False

    def test_double_statement(self):
        assert is_readonly_sql("SELECT * FROM t; SELECT * FROM t2") is False

    def test_injection_with_comment_prefix(self):
        assert is_readonly_sql("SELECT 1; DELETE FROM orders -- x") is False


# ---------------------------------------------------------------------------
# 3. is_readonly_sql — Layer 2 关键词黑名单
# ---------------------------------------------------------------------------

class TestKeywordBlacklist:
    @pytest.mark.parametrize("sql", [
        "INSERT INTO t VALUES (1)",
        "UPDATE t SET a = 1",
        "DELETE FROM t",
        "REPLACE INTO t VALUES (1)",
        "MERGE INTO t USING s ON t.id = s.id WHEN MATCHED THEN UPDATE SET a = 1",
        "GRANT ALL ON db.* TO 'u'@'%'",
        "REVOKE SELECT ON db.t FROM 'u'@'%'",
        "FLUSH PRIVILEGES",
        "LOAD DATA INFILE '/tmp/x' INTO TABLE t",
        "SELECT * FROM t INTO OUTFILE '/tmp/x'",
        "CALL my_proc()",
        "EXECUTE my_stmt",
        "COMMIT",
        "ROLLBACK",
        "START TRANSACTION",
    ])
    def test_forbidden_keywords_rejected(self, sql):
        assert is_readonly_sql(sql) is False, f"应拒绝: {sql}"

    @pytest.mark.parametrize("sql", [
        "DROP TABLE users",
        "ALTER TABLE t ADD COLUMN c INT",
        "TRUNCATE TABLE t",
        "RENAME TABLE a TO b",
        "CREATE TABLE t (id INT)",
        "CREATE OR REPLACE VIEW v AS SELECT 1",
        "CREATE DATABASE hacked",
    ])
    def test_ddl_rejected(self, sql):
        assert is_readonly_sql(sql) is False, f"应拒绝: {sql}"

    def test_case_insensitive(self):
        assert is_readonly_sql("insert into t values (1)") is False
        assert is_readonly_sql("DrOp TaBlE users") is False

    def test_keyword_inside_word_not_flagged(self):
        # 表名包含 update 子串（如 user_update_log）不应误杀 —— word boundary
        assert is_readonly_sql("SELECT * FROM dwd.user_update_log") is True


# ---------------------------------------------------------------------------
# 4. is_readonly_sql — Layer 3 AST 白名单
# ---------------------------------------------------------------------------

class TestAstWhitelist:
    def test_unparseable_sql_rejected(self):
        # 无法解析的 SQL 一律拒绝（fail-closed）
        assert is_readonly_sql("THIS IS NOT SQL AT ALL !!!") is False

    def test_set_statement_rejected(self):
        assert is_readonly_sql("SET GLOBAL max_connections = 1000") is False

    def test_use_statement_rejected(self):
        assert is_readonly_sql("USE production_db") is False


# ---------------------------------------------------------------------------
# 5. assert_readonly_sql
# ---------------------------------------------------------------------------

class TestAssertReadonly:
    def test_valid_sql_passes(self):
        assert_readonly_sql("SELECT 1")  # 不应抛异常

    def test_invalid_sql_raises_valueerror(self):
        with pytest.raises(ValueError, match="仅允许执行只读查询"):
            assert_readonly_sql("DROP TABLE users")

    def test_error_message_contains_sql_preview(self):
        with pytest.raises(ValueError, match="DROP TABLE"):
            assert_readonly_sql("DROP TABLE users")


# ---------------------------------------------------------------------------
# 6. extract_table_names
# ---------------------------------------------------------------------------

class TestExtractTableNames:
    def test_single_table_with_schema(self):
        assert extract_table_names("SELECT * FROM dwm.user_active") == ["dwm.user_active"]

    def test_join_multiple_tables(self):
        sql = "SELECT * FROM dwd.a JOIN dws.b ON a.id = b.id"
        names = extract_table_names(sql)
        assert "dwd.a" in names
        assert "dws.b" in names
        assert len(names) == 2

    def test_cte_excluded(self):
        sql = """
        WITH tmp AS (SELECT user_id FROM ods.user)
        SELECT * FROM tmp JOIN dws.agg ON tmp.user_id = agg.user_id
        """
        names = extract_table_names(sql)
        assert "tmp" not in names
        assert "ods.user" in names
        assert "dws.agg" in names

    def test_dedup_repeated_table(self):
        sql = "SELECT * FROM dwd.a UNION ALL SELECT * FROM dwd.a"
        assert extract_table_names(sql) == ["dwd.a"]

    def test_subquery_table_extracted(self):
        sql = "SELECT * FROM (SELECT * FROM ods.event) t"
        assert extract_table_names(sql) == ["ods.event"]

    def test_empty_sql_returns_empty(self):
        assert extract_table_names("") == []
        assert extract_table_names(None) == []  # type: ignore[arg-type]

    def test_unparseable_returns_empty(self):
        assert extract_table_names("NOT VALID SQL !!!") == []


# ---------------------------------------------------------------------------
# 7. inject_limit_if_missing
# ---------------------------------------------------------------------------

class TestInjectLimit:
    def test_injects_limit_when_missing(self):
        assert inject_limit_if_missing("SELECT * FROM t").endswith("LIMIT 500")

    def test_custom_limit_value(self):
        assert inject_limit_if_missing("SELECT * FROM t", limit=100).endswith("LIMIT 100")

    def test_no_double_injection(self):
        sql = "SELECT * FROM t LIMIT 10"
        assert inject_limit_if_missing(sql) == sql

    def test_show_statement_untouched(self):
        assert inject_limit_if_missing("SHOW TABLES") == "SHOW TABLES"

    def test_strips_trailing_semicolon_before_inject(self):
        result = inject_limit_if_missing("SELECT * FROM t;")
        assert result == "SELECT * FROM t LIMIT 500"

    def test_empty_sql_untouched(self):
        assert inject_limit_if_missing("") == ""
