"""
SQL 安全校验 — 三层防御，确保发往 StarRocks 的 SQL 100% 只读。

防御层次（由快到慢，依次执行）：
  Layer 1 – 多语句检测（分号注入）     O(n)  纯字符串
  Layer 2 – 正则关键词黑名单           O(n)  正则
  Layer 3 – SQLGlot AST 语义校验      O(n log n)  最精准

只有三层全部通过，才允许发往数据库执行。
"""
from __future__ import annotations

import logging
import re
from typing import List

import sqlglot
import sqlglot.expressions as exp

from backend.core.sql_dialect import PARSE_DIALECT, parse_sql

logger = logging.getLogger(__name__)

# ── Layer 3: 允许的只读 AST 节点类型 ────────────────────────────────────────
_READONLY_STMT_TYPES = (
    exp.Select,   # SELECT / WITH ... SELECT
    exp.Show,     # SHOW TABLES / SHOW DATABASES / SHOW CREATE TABLE
    exp.Describe, # DESC table
)

# ── Layer 2: 禁止关键词（大写正则，word boundary）───────────────────────────
# 涵盖 DML 写操作、DDL、权限操作、事务提交。
# 设计选择：此层不剥离字符串字面量，而是直接扫描原始文本。
# 特例：SHOW CREATE TABLE / SHOW CREATE VIEW 等为只读元数据查询，CREATE 仅在此语境下放行。
# DDL 写操作（不含 CREATE，CREATE 单独处理以放行 SHOW CREATE）
_FORBIDDEN_DDL = re.compile(
    r"\b(DROP|ALTER|TRUNCATE|RENAME)\b",
    re.IGNORECASE,
)
# 独立的 CREATE（非 SHOW CREATE 的一部分）→ 拒绝
# 匹配语句开头或分号后的 CREATE TABLE/VIEW/DATABASE/INDEX 等
_STANDALONE_CREATE = re.compile(
    r"(?:^|;\s*)\s*CREATE\s+(?:OR\s+REPLACE\s+)?(?:TABLE|VIEW|DATABASE|INDEX|FUNCTION|PROCEDURE|SCHEMA)\b",
    re.IGNORECASE,
)
# DML 写操作 + 权限/系统/事务
_FORBIDDEN_KEYWORDS = re.compile(
    r"\b("
    r"INSERT|UPDATE|DELETE|REPLACE|MERGE|UPSERT"       # DML 写
    r"|GRANT|REVOKE|FLUSH|RESET"                       # 权限/系统
    r"|LOAD\s+DATA|IMPORT|EXPORT|OUTFILE"              # 数据导入导出
    r"|INTO\s+OUTFILE|INTO\s+DUMPFILE"                 # 文件写出
    r"|CALL|EXECUTE|EXEC"                              # 存储过程
    r"|COMMIT|ROLLBACK|SAVEPOINT|START\s+TRANSACTION"  # 事务
    r")\b",
    re.IGNORECASE,
)

# ── Layer 1: 多语句分隔符检测（简单却有效）──────────────────────────────────
# SQL 注入常见手法：SELECT 1; DROP TABLE ...
# 允许字符串字面量中出现分号（在引号内），只检测"裸露"的分号
_BARE_SEMICOLON = re.compile(
    r"""(?x)
    (                          # 跳过字符串字面量
        '(?:[^'\\]|\\.)*'      # 单引号字符串
      | "(?:[^"\\]|\\.)*"      # 双引号字符串
      | `(?:[^`])*`            # 反引号标识符
    )
    | (;)                      # 裸露分号（捕获组 2）
    """,
)


# ── 公开接口 ──────────────────────────────────────────────────────────────────

def is_readonly_sql(sql: str, dialect: str = PARSE_DIALECT) -> bool:
    """
    判断 SQL 是否完全只读，三层校验全部通过才返回 True。

    Args:
        sql:     待校验 SQL 字符串
        dialect: SQLGlot 解析方言；默认遵循全局 StarRocks-first 策略

    Returns:
        True  — 安全，可以发往数据库
        False — 拒绝，包含写操作或无法解析
    """
    sql = (sql or "").strip()
    if not sql:
        return False

    # ── Layer 1: 多语句检测 ─────────────────────────────────────────────
    if _has_multiple_statements(sql):
        logger.warning("sql_safety [L1]: rejected multi-statement SQL")
        return False

    # ── Layer 2: 关键词黑名单 ───────────────────────────────────────────
    for pattern, label in [
        (_FORBIDDEN_DDL, "forbidden DDL"),
        (_STANDALONE_CREATE, "standalone CREATE (not SHOW CREATE)"),
        (_FORBIDDEN_KEYWORDS, "forbidden keyword"),
    ]:
        match = pattern.search(sql)
        if match:
            logger.warning(
                "sql_safety [L2]: rejected %s '%s'", label, match.group()
            )
            return False

    # ── Layer 3: SQLGlot AST 语义校验 ──────────────────────────────────
    return _is_readonly_by_ast(sql, dialect)


def extract_table_names(sql: str, dialect: str = PARSE_DIALECT) -> List[str]:
    """
    从 SQL 中提取所有引用的表名（包含 schema 前缀，如 dwm.user_active）。
    用于执行前验证表是否存在，避免 StarRocks 返回 "Unknown table" 错误。

    Returns:
        去重后的表名列表，保留 schema.table 格式（如 ["dwm.user_active", "ads.result"]）
    """
    sql = (sql or "").strip()
    if not sql:
        return []
    try:
        statements = parse_sql(
            sql, dialect=dialect, error_level=sqlglot.ErrorLevel.RAISE,
        )
    except Exception as exc:
        logger.warning("extract_table_names: sqlglot parse failed: %s | SQL: %.120s", exc, sql[:120])
        return []

    tables: List[str] = []
    for stmt in (statements or []):
        if stmt is None:
            continue

        # Collect CTE names so we can exclude them
        cte_names: set = set()
        for with_expr in stmt.find_all(exp.With):
            for cte in with_expr.expressions:
                if isinstance(cte, exp.CTE) and cte.alias:
                    cte_names.add(cte.alias.lower())

        for table_expr in stmt.find_all(exp.Table):
            name = table_expr.name
            if not name:
                continue
            # Skip CTE references (they are not real tables)
            if name.lower() in cte_names:
                continue
            # Skip tables inside subquery FROM that are actually CTE refs
            db = table_expr.args.get("db")
            full_name = f"{db.name}.{name}" if db else name
            if full_name and full_name not in tables:
                tables.append(full_name)
    return tables


def assert_readonly_sql(sql: str, dialect: str = PARSE_DIALECT) -> None:
    """
    与 is_readonly_sql 相同，但在不合法时直接抛出 ValueError，方便在 execute_query 中调用。
    """
    if not is_readonly_sql(sql, dialect):
        raise ValueError(
            f"出于数据安全考虑，仅允许执行只读查询（SELECT / SHOW / DESC）。"
            f"当前 SQL 被系统拒绝执行。SQL 预览: {sql[:120]}"
        )


def inject_limit_if_missing(sql: str, limit: int = 500, dialect: str = PARSE_DIALECT) -> str:
    """
    如果 SELECT 语句末尾没有 LIMIT 子句，自动注入 LIMIT N，避免 StarRocks 全表扫描。

    规则：
      - 只处理 SELECT 语句（SHOW / DESC 原样返回）
      - 已有 LIMIT 则不重复注入
      - 解析失败则原样返回（不阻断主流程）

    Args:
        sql:     待处理 SQL
        limit:   注入的行数上限，默认与 MAX_RESULT_ROWS 一致
        dialect: SQLGlot 方言

    Returns:
        注入 LIMIT 后的 SQL 字符串
    """
    sql = (sql or "").strip()
    if not sql:
        return sql
    try:
        stmts = parse_sql(sql, dialect=dialect, error_level=sqlglot.ErrorLevel.RAISE)
        stmt = stmts[0] if stmts else None
        if not isinstance(stmt, exp.Select):
            return sql
        if stmt.find(exp.Limit):
            return sql
        return sql.rstrip().rstrip(";") + f" LIMIT {limit}"
    except Exception:
        return sql


# ── 内部实现 ──────────────────────────────────────────────────────────────────

def _has_multiple_statements(sql: str) -> bool:
    """
    检测是否存在多条语句（裸露分号）。
    允许末尾单个分号（e.g. SELECT 1;），但拒绝中间出现多个。
    """
    # 去掉末尾分号再检测
    stripped = sql.rstrip().rstrip(";").rstrip()
    bare_semicolons = [m for m in _BARE_SEMICOLON.finditer(stripped) if m.group(2)]
    return len(bare_semicolons) > 0


def _is_readonly_by_ast(sql: str, dialect: str) -> bool:
    """
    用 SQLGlot 将 SQL 解析为 AST，校验每条语句的根节点类型。
    """
    try:
        statements: List[exp.Expression] = parse_sql(
            sql, dialect=dialect, error_level=sqlglot.ErrorLevel.RAISE,
        )
    except Exception as exc:
        logger.warning("sql_safety [L3]: parse error: %s — rejecting SQL", exc)
        return False

    if not statements:
        logger.warning("sql_safety [L3]: no statements parsed — rejecting")
        return False

    for stmt in statements:
        if stmt is None:
            continue
        if not isinstance(stmt, _READONLY_STMT_TYPES):
            logger.warning(
                "sql_safety [L3]: rejected AST type %s", type(stmt).__name__
            )
            return False

    return True
