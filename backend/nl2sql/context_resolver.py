from __future__ import annotations

from backend.context import DataContextService
from backend.context.schemas import DataContext


class ContextResolver:
    def __init__(self, service: DataContextService | None = None) -> None:
        self.service = service or DataContextService()

    def resolve(self, question: str, user_id: str | None = None) -> DataContext:
        return self.service.get_context(question, purpose="nl2sql", user_id=user_id)
