from __future__ import annotations

from typing import Any

from backend.db.starrocks import StarRocksDB
from backend.services.redis_service import get_cached_query_result, set_cached_query_result


class CachedStarRocksWorkflowDatabase:
    """Governed database adapter used by the NL2SQL graph.

    It preserves the existing Redis query cache while every cache miss still
    crosses StarRocksDB's AST/read-only execution boundary.
    """

    def __init__(self, database: StarRocksDB) -> None:
        self.database = database
        self.cache_hit = False

    async def explain_query(self, sql: str) -> tuple[bool, str, list[str]]:
        return await self.database.explain_query(sql)

    async def check_tables_exist(self, table_names: list[str]) -> dict[str, bool]:
        return await self.database.check_tables_exist(table_names)

    async def execute_query(
        self, sql: str, max_rows: int = 500,
    ) -> tuple[list[str], list[list[Any]]]:
        cached = await get_cached_query_result(sql)
        if cached:
            self.cache_hit = True
            return cached["columns"], cached["rows"]
        columns, rows = await self.database.execute_query(sql, max_rows=max_rows)
        await set_cached_query_result(sql, columns, rows)
        return columns, rows
