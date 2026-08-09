from __future__ import annotations

from abc import ABC, abstractmethod

from backend.context.schemas import DataContext


class SQLGenerator(ABC):
    name = "unknown"

    @abstractmethod
    async def generate(self, question: str, context: DataContext, history: list[dict] | None = None) -> str:
        raise NotImplementedError

    async def heal(
        self, question: str, sql: str, errors: list[str], context: DataContext,
        history: list[dict] | None = None,
    ) -> str:
        return ""
