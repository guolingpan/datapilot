from __future__ import annotations

from functools import lru_cache

from .adapters import VannaSQLGenerator
from .context_resolver import ContextResolver
from .graph import NL2SQLWorkflow
from .graph.nodes import WorkflowDatabase
from .schemas import SQLCandidate, SQLValidationResult, ValidationIssue
from .sql_generator import SQLGenerator
from .sql_validator import SQLValidator


class NL2SQLService:
    """Stable facade over the LangGraph Trusted NL2SQL workflow."""

    def __init__(
        self,
        generator: SQLGenerator | None = None,
        resolver: ContextResolver | None = None,
        validator: SQLValidator | None = None,
        database: WorkflowDatabase | None = None,
    ) -> None:
        self.generator = generator or VannaSQLGenerator()
        self.resolver = resolver or ContextResolver()
        self.validator = validator or SQLValidator()
        self.database = database

    def _workflow(self, database: WorkflowDatabase | None = None) -> NL2SQLWorkflow:
        return NL2SQLWorkflow(
            generator=self.generator,
            resolver=self.resolver,
            validator=self.validator,
            database=database if database is not None else self.database,
        )

    async def generate(
        self,
        question: str,
        *,
        history: list[dict] | None = None,
        user_id: str | None = None,
        heal_once: bool = True,
        session_id: str = "",
    ) -> SQLCandidate:
        """Generate and statically validate SQL without touching a database."""
        return await self.run(
            question,
            history=history,
            user_id=user_id,
            session_id=session_id,
            max_retries=1 if heal_once else 0,
            enable_explain=False,
            enable_execution=False,
        )

    async def run(
        self,
        question: str,
        *,
        history: list[dict] | None = None,
        user_id: str | None = None,
        session_id: str = "",
        max_retries: int = 1,
        max_rows: int = 500,
        enable_explain: bool = False,
        enable_execution: bool = False,
        database: WorkflowDatabase | None = None,
    ) -> SQLCandidate:
        state = await self._workflow(database).run(
            question,
            session_id=session_id,
            user_id=user_id,
            messages=history,
            max_retries=max_retries,
            max_rows=max_rows,
            enable_explain=enable_explain,
            enable_execution=enable_execution,
        )
        rejected = bool(state.get("rejected")) or state.get("status") == "SAFETY_REJECTED"
        sql = state.get("generated_sql", "")
        if rejected and not sql:
            sql = f"-- 请求已拒绝：{state.get('error', '不符合只读查询边界')}"
        validation = state.get("validation_result")
        if validation is None:
            validation = SQLValidationResult(
                valid=False,
                level="L0",
                issues=[ValidationIssue(
                    level="error",
                    code=(state.get("error_codes") or ["workflow_error"])[0],
                    message=state.get("error", "NL2SQL workflow failed"),
                )],
            )
        return SQLCandidate(
            question=question,
            sql=sql,
            generator=state.get("generator", "policy_guard" if rejected else self.generator.name),
            context=state["context"],
            validation=validation,
            attempts=state.get("retry_count", 0) + (0 if rejected else 1),
            rejected=rejected,
            rejection_reason=state.get("error") if rejected else None,
            workflow_status=state.get("status", "NON_RETRYABLE_ERROR"),
            trace=list(state.get("trace", [])),
            latency=dict(state.get("latency", {})),
            total_latency_ms=state.get("total_latency_ms", 0.0),
            explain_result=state.get("explain_result"),
            execution_result=state.get("execution_result"),
            summary=state.get("summary"),
            error=state.get("error") or None,
        )

    async def run_governed_sql(
        self,
        question: str,
        sql: str,
        *,
        session_id: str = "",
        user_id: str | None = None,
        max_rows: int = 200,
    ) -> SQLCandidate:
        """Run deterministic metric SQL through the identical trusted graph.

        The supplied SQL must already come from governed code. It is still
        parsed, schema-checked, safety-checked, EXPLAINed and only then run.
        Auto-heal is disabled so an LLM cannot change a governed formula.
        """
        service = NL2SQLService(
            generator=_GovernedSQLGenerator(sql),
            resolver=self.resolver,
            validator=self.validator,
            database=self.database,
        )
        return await service.run(
            question,
            session_id=session_id,
            user_id=user_id,
            max_retries=0,
            max_rows=max_rows,
            enable_explain=True,
            enable_execution=True,
        )


class _GovernedSQLGenerator(SQLGenerator):
    name = "governed_metric_builder"

    def __init__(self, sql: str) -> None:
        self.sql = sql

    async def generate(self, question, context, history=None) -> str:
        return self.sql


@lru_cache(maxsize=1)
def get_nl2sql_service() -> NL2SQLService:
    return NL2SQLService()
