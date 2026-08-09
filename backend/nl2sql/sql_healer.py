from __future__ import annotations

from backend.context.schemas import DataContext

from .sql_generator import SQLGenerator


class SQLHealer:
    def __init__(self, generator: SQLGenerator) -> None:
        self.generator = generator

    async def heal(self, question: str, sql: str, errors: list[str], context: DataContext,
                   history: list[dict] | None = None) -> str:
        return await self.generator.heal(question, sql, errors, context, history)
