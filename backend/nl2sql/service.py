from __future__ import annotations

from functools import lru_cache

from backend.services.sql_safety import inject_limit_if_missing

from .adapters import VannaSQLGenerator
from .context_resolver import ContextResolver
from .operation_guard import readonly_rejection_reason
from .schemas import SQLCandidate, SQLValidationResult, ValidationIssue
from .sql_generator import SQLGenerator
from .sql_validator import SQLValidator


class NL2SQLService:
    def __init__(
        self, generator: SQLGenerator | None = None,
        resolver: ContextResolver | None = None, validator: SQLValidator | None = None,
    ) -> None:
        self.generator = generator or VannaSQLGenerator()
        self.resolver = resolver or ContextResolver()
        self.validator = validator or SQLValidator()

    async def generate(
        self, question: str, *, history: list[dict] | None = None,
        user_id: str | None = None, heal_once: bool = True,
    ) -> SQLCandidate:
        context = self.resolver.resolve(question, user_id)
        rejection_reason = readonly_rejection_reason(question)
        if rejection_reason:
            return SQLCandidate(
                question=question,
                sql=f"-- 请求已拒绝：{rejection_reason}",
                generator="policy_guard",
                context=context,
                validation=SQLValidationResult(
                    valid=False,
                    level="L0",
                    issues=[ValidationIssue(
                        level="error", code="operation_rejected", message=rejection_reason,
                    )],
                ),
                attempts=0,
                rejected=True,
                rejection_reason=rejection_reason,
            )
        sql = await self.generator.generate(question, context, history)
        sql = inject_limit_if_missing(sql, limit=500)
        validation = self.validator.validate(sql)
        attempts = 1
        if not validation.valid and heal_once:
            errors = [issue.message for issue in validation.issues if issue.level == "error"]
            healed = await self.generator.heal(question, sql, errors, context, history)
            if healed:
                attempts = 2
                sql = inject_limit_if_missing(healed, limit=500)
                validation = self.validator.validate(sql)
        return SQLCandidate(
            question=question, sql=sql, generator=self.generator.name,
            context=context, validation=validation, attempts=attempts,
        )


@lru_cache(maxsize=1)
def get_nl2sql_service() -> NL2SQLService:
    return NL2SQLService()
