from __future__ import annotations

from dataclasses import dataclass
from typing import Protocol

from backend.db.starrocks import StarRocksDB, get_starrocks


class EvaluationExecutor(Protocol):
    async def explain(self, sql: str) -> tuple[bool, str]: ...
    async def execute(self, sql: str) -> tuple[bool, str]: ...


@dataclass
class StarRocksEvaluationExecutor:
    """Optional read-only database probe used only when explicitly enabled."""

    starrocks: StarRocksDB | None = None
    max_rows: int = 1

    def __post_init__(self) -> None:
        if self.starrocks is None:
            self.starrocks = get_starrocks()

    async def explain(self, sql: str) -> tuple[bool, str]:
        assert self.starrocks is not None
        ok, error, _warnings = await self.starrocks.explain_query(sql)
        return ok, error

    async def execute(self, sql: str) -> tuple[bool, str]:
        assert self.starrocks is not None
        try:
            await self.starrocks.execute_query(sql, max_rows=self.max_rows)
            return True, ""
        except Exception as exc:
            return False, str(exc)

