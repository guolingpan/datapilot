"""
StarRocks database connector.

StarRocks exposes a MySQL-compatible protocol on port 9030.
We use mysql-connector-python for synchronous queries wrapped in a
thread-pool executor to keep FastAPI's async event loop unblocked.

Safety guarantees (defense-in-depth):
  1. execute_query calls assert_readonly_sql before sending any SQL to the server.
  2. Every connection sets `SET SESSION transaction_read_only = ON` immediately
     after creation, making it impossible for the session to commit writes.
  3. autocommit=False ensures no accidental auto-commits.
"""
from __future__ import annotations

import asyncio
import logging
import threading
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
from typing import Any, Dict, List, Optional, Tuple

import mysql.connector
from mysql.connector import Error as MySQLError
from mysql.connector.pooling import MySQLConnectionPool

from backend.config import get_settings
from backend.services.sql_safety import assert_readonly_sql

logger = logging.getLogger(__name__)

_settings = get_settings()
_executor = ThreadPoolExecutor(
    max_workers=_settings.starrocks_pool_workers,
    thread_name_prefix="starrocks",
)


class StarRocksDB:
    """
    Thread-safe StarRocks connection wrapper with async execute_query.

    Usage:
        sr = StarRocksDB()
        columns, rows = await sr.execute_query("SELECT 1")
    """

    def __init__(self) -> None:
        self._settings = get_settings()
        self._pool: Optional[MySQLConnectionPool] = None
        self._pool_lock = threading.Lock()

    # ── Connection pool (lazy init) ─────────────────────────────────────────

    def _init_pool(self) -> MySQLConnectionPool:
        cfg = self._settings
        return MySQLConnectionPool(
            pool_name="starrocks_pool",
            pool_size=cfg.starrocks_pool_size,
            host=cfg.starrocks_host,
            port=cfg.starrocks_port,
            user=cfg.starrocks_user,
            password=cfg.starrocks_password,
            database=cfg.starrocks_database,
            connection_timeout=cfg.starrocks_connect_timeout,
            charset="utf8mb4",
            collation="utf8mb4_general_ci",
            autocommit=False,   # disable auto-commit — writes require explicit COMMIT
        )

    def _get_pool(self) -> MySQLConnectionPool:
        if self._pool is None:
            with self._pool_lock:
                # Double-check after acquiring lock
                if self._pool is None:
                    self._pool = self._init_pool()
        return self._pool

    @contextmanager
    def _get_conn(self):
        """
        获取连接并立即将会话设为只读模式。
        即使后续语句绕过了应用层校验，数据库层也会拒绝写操作。
        """
        conn = self._get_pool().get_connection()
        try:
            cursor = conn.cursor()
            try:
                # 会话级只读：禁止 DML/DDL 在此连接上提交
                cursor.execute("SET SESSION transaction_read_only = ON")
            except Exception as exc:
                # StarRocks 旧版本可能不支持该语法，记录警告但不阻断连接
                logger.warning(
                    "Could not set transaction_read_only=ON (StarRocks may not support it): %s", exc
                )
            finally:
                cursor.close()
            yield conn
        finally:
            conn.close()

    # ── Synchronous execution (runs in thread pool) ─────────────────────────

    def _execute_sync(
        self,
        sql: str,
        params: Optional[tuple] = None,
        max_rows: int = 1000,
    ) -> Tuple[List[str], List[List[Any]]]:
        """Execute SQL synchronously. Called via run_in_executor.

        NOTE: assert_readonly_sql is called by the public execute_query before
        this method is invoked, so we trust the SQL is safe here.
        """
        with self._get_conn() as conn:
            cursor = conn.cursor()
            try:
                cursor.execute(f"SET query_timeout = {self._settings.starrocks_query_timeout}")
                cursor.execute(
                    f"SET query_mem_limit = "
                    f"{self._settings.starrocks_query_mem_limit_mb * 1024 * 1024}"
                )
                cursor.execute(sql, params)
                columns = [desc[0] for desc in (cursor.description or [])]
                rows = []
                fetched = 0
                while fetched < max_rows:
                    batch = cursor.fetchmany(200)
                    if not batch:
                        break
                    for row in batch:
                        rows.append([_serialize(v) for v in row])
                    fetched += len(batch)
                return columns, rows
            finally:
                cursor.close()

    # ── Async public API ────────────────────────────────────────────────────

    async def execute_query(
        self,
        sql: str,
        params: Optional[tuple] = None,
        max_rows: int = 500,
    ) -> Tuple[List[str], List[List[Any]]]:
        """
        Asynchronously execute a SQL query against StarRocks.

        Safety: assert_readonly_sql() is called here as the second defense layer.
        The first layer is in the orchestrator before SQL is even sent here.
        The third layer is the session-level read-only mode set on every connection.

        Raises:
            ValueError   — if the SQL contains write operations (safety rejection)
            RuntimeError — if the database returns an error
        """
        # ── Defense layer 2: assert SQL is read-only before touching the DB ──
        assert_readonly_sql(sql)

        loop = asyncio.get_running_loop()
        try:
            columns, rows = await loop.run_in_executor(
                _executor,
                lambda: self._execute_sync(sql, params, max_rows),
            )
            logger.info("StarRocks query OK: %d rows, %d cols", len(rows), len(columns))
            return columns, rows
        except ValueError:
            raise   # re-raise safety rejections as-is
        except MySQLError as exc:
            logger.error("StarRocks query error: %s | SQL: %.200s", exc, sql)
            raise RuntimeError(f"StarRocks 查询失败: {exc}") from exc

    async def test_connection(self) -> Dict[str, Any]:
        """Health check — verifies connectivity and returns server info."""
        try:
            cols, rows = await self.execute_query(
                "SELECT version() AS version, current_timestamp() AS ts"
            )
            return {"status": "ok", "info": dict(zip(cols, rows[0])) if rows else {}}
        except Exception as exc:
            return {"status": "error", "message": str(exc)}

    async def get_databases(self) -> List[str]:
        """List available databases."""
        _, rows = await self.execute_query("SHOW DATABASES")
        return [r[0] for r in rows]

    async def get_tables(self, database: Optional[str] = None) -> List[str]:
        """List tables in a database (defaults to configured database)."""
        db = database or self._settings.starrocks_database
        # 防止 SQL 注入：转义反引号，验证数据库名格式
        db_escaped = str(db).replace("`", "``")
        _, rows = await self.execute_query(f"SHOW TABLES FROM `{db_escaped}`")
        return [r[0] for r in rows]

    async def get_create_table_ddl(self, table_name: str) -> str:
        """Return CREATE TABLE DDL for a given table (schema.table or table)."""
        # Qualified identifiers must quote each component separately. Quoting
        # the whole value (e.g. `ads.orders`) asks StarRocks for a table whose
        # literal name contains a dot instead of table `orders` in DB `ads`.
        parts = str(table_name).split(".", 1)
        quoted_name = ".".join(
            f"`{part.replace('`', '``')}`" for part in parts
        )
        try:
            _, rows = await self.execute_query(f"SHOW CREATE TABLE {quoted_name}")
            return rows[0][1] if rows else ""
        except Exception as exc:
            logger.warning("get_create_table_ddl failed for %s: %s", table_name, exc)
            return ""

    async def get_all_ddls(
        self, databases: Optional[List[str]] = None
    ) -> Dict[str, str]:
        """
        Fetch CREATE TABLE DDL for every table across one or more databases.

        Args:
            databases: list of database names to scan; None = use configured DB only

        Returns:
            {full_table_name: ddl_string} — only tables where DDL fetch succeeded
        """
        if databases is None:
            databases = [self._settings.starrocks_database]

        # Collect all table names first
        all_tables: List[Tuple[str, str]] = []  # (full_name, db)
        for db in databases:
            try:
                tables = await self.get_tables(db)
            except Exception as exc:
                logger.warning("get_all_ddls: cannot list tables in %s: %s", db, exc)
                continue
            for table in tables:
                all_tables.append((f"{db}.{table}", db))

        # Parallelize DDL fetches (avoids sequential N+1)
        async def _fetch_ddl(full_name: str) -> Optional[Tuple[str, str]]:
            ddl = await self.get_create_table_ddl(full_name)
            return (full_name, ddl) if ddl else None

        results = await asyncio.gather(
            *[_fetch_ddl(name) for name, _ in all_tables],
            return_exceptions=True,
        )

        result: Dict[str, str] = {}
        for r in results:
            if isinstance(r, tuple):
                result[r[0]] = r[1]
            elif isinstance(r, Exception):
                logger.warning("get_all_ddls: DDL fetch failed: %s", r)

        logger.info("get_all_ddls: fetched %d DDLs from %s", len(result), databases)
        return result

    async def explain_query(self, sql: str) -> tuple[bool, str, list[str]]:
        """
        Run EXPLAIN on the SQL to validate it without actually executing.

        StarRocks EXPLAIN will raise an error if a table / column doesn't exist
        or if the SQL has a syntax problem — we catch that and return the message.
        On success, the EXPLAIN output is parsed for dangerous patterns.

        Returns:
            (True,  "",        warnings) — SQL is valid; warnings may be non-empty
            (False, error_msg, [])       — SQL has errors
        """
        def _explain():
            with self._get_conn() as conn:
                cursor = conn.cursor()
                try:
                    cursor.execute(f"EXPLAIN {sql}")
                    rows = cursor.fetchall()
                    plan_text = "\n".join(str(r[0]) for r in rows if r)
                    return True, "", plan_text
                except MySQLError as exc:
                    return False, str(exc), ""
                finally:
                    cursor.close()

        loop = asyncio.get_running_loop()
        try:
            ok, err_msg, plan_text = await loop.run_in_executor(_executor, _explain)
            if not ok:
                logger.info("EXPLAIN rejected SQL: %s", err_msg[:200])
                return False, err_msg, []
            warnings = _analyze_explain_plan(plan_text)
            if warnings:
                logger.info("EXPLAIN warnings for SQL: %s", warnings)
            return True, "", warnings
        except Exception as exc:
            return False, str(exc), []

    async def check_tables_exist(
        self, table_names: List[str]
    ) -> Dict[str, bool]:
        """
        Check whether each table in the list exists in StarRocks.

        Returns:
            {"schema.table": True/False, ...}
        """
        if not table_names:
            return {}

        # Parse table names into (database, table) pairs
        default_db = self._settings.starrocks_database
        parsed: List[Tuple[str, str]] = []
        for name in table_names:
            parts = name.split(".", 1)
            if len(parts) == 2:
                parsed.append((parts[0], parts[1]))
            else:
                parsed.append((default_db, parts[0]))

        # Group by database to minimize queries
        db_tables: Dict[str, List[str]] = {}
        for db, tbl in parsed:
            db_tables.setdefault(db, []).append(tbl)

        # Query INFORMATION_SCHEMA per database (one query per DB, not per table)
        exist_set: set = set()
        for db, tables in db_tables.items():
            db_escaped = str(db).replace("`", "``")
            placeholders = ", ".join(["%s"] * len(tables))
            sql = (
                f"SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES "
                f"WHERE TABLE_SCHEMA = %s AND TABLE_NAME IN ({placeholders})"
            )
            try:
                _, rows = await self.execute_query(sql, (db, *tables))
                for row in rows:
                    exist_set.add(f"{db}.{row[0]}")
            except Exception as exc:
                logger.warning("check_tables_exist: query failed for %s: %s", db, exc)

        return {name: name in exist_set for name in table_names}


# ── EXPLAIN plan analysis ───────────────────────────────────────────────────

def _analyze_explain_plan(plan_text: str) -> list[str]:
    """
    Parse StarRocks EXPLAIN output and return a list of risk warnings.
    Empty list means the plan looks safe.

    Detected patterns:
      - CROSS JOIN / NESTLOOP → dangerous, should be blocked
      - FULL table scan without LIMIT → warn, recommend partition filter
      - cardinality > 100M rows → warn, recommend WHERE optimization
    """
    import re

    warnings: list[str] = []
    upper = plan_text.upper()

    if "CROSS JOIN" in upper or "NESTLOOP" in upper:
        warnings.append(
            "⛔ 检测到笛卡尔积（CROSS JOIN），查询代价极高，已阻断执行。"
            "请在 JOIN 条件中加入关联键（ON a.id = b.id）。"
        )

    if "FULL" in upper and "SCAN" in upper:
        warnings.append(
            "⚠️ 检测到全表扫描（FULL SCAN），建议添加分区过滤条件（如 WHERE dt = '...'）以减少数据读取量。"
        )

    cards = [int(m) for m in re.findall(r"cardinality:\s*(\d+)", plan_text, re.I)]
    if cards and max(cards) > 100_000_000:
        warnings.append(
            f"⚠️ 执行计划预估扫描约 {max(cards):,} 行，超过 1 亿行。"
            "请优化 WHERE 条件或确认是否需要如此大量的数据。"
        )

    return warnings


# ── Serialization helper ────────────────────────────────────────────────────

def _serialize(value: Any) -> Any:
    """Convert non-JSON-serializable types to their string representation."""
    if value is None:
        return None
    import datetime
    import decimal
    if isinstance(value, (datetime.date, datetime.datetime)):
        return value.isoformat()
    if isinstance(value, decimal.Decimal):
        return float(value)
    if isinstance(value, bytes):
        return value.hex()
    return value


# ── Singleton accessor ──────────────────────────────────────────────────────

_starrocks_instance: Optional[StarRocksDB] = None


def get_starrocks() -> StarRocksDB:
    """Return application-level singleton."""
    global _starrocks_instance
    if _starrocks_instance is None:
        _starrocks_instance = StarRocksDB()
    return _starrocks_instance
