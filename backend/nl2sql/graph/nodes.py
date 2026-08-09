from __future__ import annotations

import time
from typing import Any, Protocol

from backend.nl2sql.context_resolver import ContextResolver
from backend.nl2sql.operation_guard import readonly_rejection_reason
from backend.nl2sql.result_summarizer import LocalResultSummarizer
from backend.nl2sql.sql_generator import SQLGenerator
from backend.nl2sql.sql_healer import SQLHealer
from backend.nl2sql.sql_validator import SQLValidator
from backend.services.sql_safety import inject_limit_if_missing

from .state import NL2SQLState, TraceStep


class WorkflowDatabase(Protocol):
    async def explain_query(self, sql: str) -> tuple[bool, str, list[str]]: ...
    async def execute_query(
        self, sql: str, max_rows: int = 500,
    ) -> tuple[list[str], list[list[Any]]]: ...
    async def check_tables_exist(self, table_names: list[str]) -> dict[str, bool]: ...


_RETRYABLE_VALIDATION_CODES = frozenset({
    "parse_error", "unknown_table", "unknown_column",
})
_SAFETY_VALIDATION_CODES = frozenset({
    "not_readonly", "operation_rejected", "statement_count", "cartesian_join",
})


class NL2SQLGraphNodes:
    def __init__(
        self,
        *,
        resolver: ContextResolver,
        generator: SQLGenerator,
        validator: SQLValidator,
        database: WorkflowDatabase | None = None,
        summarizer: LocalResultSummarizer | None = None,
    ) -> None:
        self.resolver = resolver
        self.generator = generator
        self.validator = validator
        self.database = database
        self.healer = SQLHealer(generator)
        self.summarizer = summarizer or LocalResultSummarizer()

    @staticmethod
    def _update(
        state: NL2SQLState, node: str, started: float, *, status: str,
        detail: str = "", **updates: Any,
    ) -> NL2SQLState:
        elapsed = round((time.perf_counter() - started) * 1000, 2)
        trace: list[TraceStep] = list(state.get("trace", []))
        trace.append({
            "node": node,
            "status": status,
            "detail": detail[:240],
            "latency_ms": elapsed,
            "retry_count": state.get("retry_count", 0),
        })
        latency = dict(state.get("latency", {}))
        latency[node] = round(latency.get(node, 0.0) + elapsed, 2)
        return {**updates, "status": status, "trace": trace, "latency": latency}

    async def resolve_context(self, state: NL2SQLState) -> NL2SQLState:
        started = time.perf_counter()
        context = self.resolver.resolve(state["question"], state.get("user_id"))
        reason = readonly_rejection_reason(state["question"])
        if reason:
            return self._update(
                state, "resolve_context", started,
                status="SAFETY_REJECTED", detail=reason,
                context=context, error=reason, error_codes=["operation_rejected"], rejected=True,
            )
        return self._update(
            state, "resolve_context", started, status="RUNNING",
            detail=f"tables={len(context.tables)}, metrics={len(context.metrics)}",
            context=context,
        )

    async def generate_sql(self, state: NL2SQLState) -> NL2SQLState:
        started = time.perf_counter()
        try:
            sql = await self.generator.generate(
                state["question"], state["context"], state.get("messages"),
            )
            sql = inject_limit_if_missing(sql or "", limit=state.get("max_rows", 500))
            if not sql:
                raise ValueError("SQL 生成结果为空")
            return self._update(
                state, "generate_sql", started, status="RUNNING",
                detail="SQL candidate generated", generated_sql=sql,
                generator=self.generator.name,
            )
        except Exception as exc:
            return self._update(
                state, "generate_sql", started, status="NON_RETRYABLE_ERROR",
                detail=str(exc), error=str(exc), error_codes=["generation_error"],
            )

    async def validate_sql(self, state: NL2SQLState) -> NL2SQLState:
        started = time.perf_counter()
        result = self.validator.validate(state.get("generated_sql", ""))
        error_codes = [issue.code for issue in result.issues if issue.level == "error"]
        # The local metadata snapshot can lag behind StarRocks. Preserve the
        # previous runtime behavior: when the only failure is an unknown table,
        # ask the governed database adapter whether every referenced table
        # actually exists. EXPLAIN remains mandatory before execution and will
        # validate its columns and engine semantics.
        if (
            error_codes
            and set(error_codes) == {"unknown_table"}
            and self.database is not None
            and hasattr(self.database, "check_tables_exist")
        ):
            try:
                existence = await self.database.check_tables_exist(result.tables)
                if result.tables and all(existence.get(table, False) for table in result.tables):
                    result = result.model_copy(update={
                        "valid": True,
                        "issues": [issue for issue in result.issues if issue.level != "error"],
                    })
                    error_codes = []
            except Exception:
                # Connectivity is handled by EXPLAIN/execute; static validation
                # remains conservative when the live check is unavailable.
                pass
        if result.valid:
            return self._update(
                state, "validate_sql", started, status="SUCCESS",
                detail="validation passed", validation_result=result,
                validated_sql=state["generated_sql"], error="", error_codes=[],
            )
        messages = [issue.message for issue in result.issues if issue.level == "error"]
        if any(code in _SAFETY_VALIDATION_CODES for code in error_codes):
            status = "SAFETY_REJECTED"
        elif error_codes and all(code in _RETRYABLE_VALIDATION_CODES for code in error_codes):
            status = "RETRYABLE_ERROR"
        else:
            status = "NON_RETRYABLE_ERROR"
        return self._update(
            state, "validate_sql", started, status=status,
            detail="; ".join(messages), validation_result=result,
            error="; ".join(messages), error_codes=error_codes,
            rejected=status == "SAFETY_REJECTED",
        )

    async def heal_sql(self, state: NL2SQLState) -> NL2SQLState:
        started = time.perf_counter()
        retry_count = state.get("retry_count", 0) + 1
        try:
            healed = await self.healer.heal(
                state["question"], state.get("generated_sql", ""),
                [state.get("error", "SQL validation failed")],
                state["context"], state.get("messages"),
            )
            if not healed:
                raise ValueError("SQL 自动修复没有返回候选 SQL")
            healed = inject_limit_if_missing(healed, limit=state.get("max_rows", 500))
            return self._update(
                {**state, "retry_count": retry_count}, "heal_sql", started,
                status="RUNNING", detail="healed SQL generated",
                generated_sql=healed, retry_count=retry_count, error="", error_codes=[],
            )
        except Exception as exc:
            return self._update(
                {**state, "retry_count": retry_count}, "heal_sql", started,
                status="NON_RETRYABLE_ERROR", detail=str(exc),
                retry_count=retry_count, error=str(exc), error_codes=["heal_failed"],
            )

    async def explain_sql(self, state: NL2SQLState) -> NL2SQLState:
        started = time.perf_counter()
        if self.database is None:
            return self._update(
                state, "explain_sql", started, status="NON_RETRYABLE_ERROR",
                detail="EXPLAIN executor is not configured", error="EXPLAIN executor is not configured",
                error_codes=["explain_unavailable"],
            )
        try:
            ok, error, warnings = await self.database.explain_query(state["validated_sql"])
        except Exception as exc:
            return self._update(
                state, "explain_sql", started, status="EXECUTION_FAILED",
                detail=str(exc), error=str(exc), error_codes=["explain_connection_error"],
            )
        result = {"passed": ok, "error": error, "warnings": warnings}
        if ok and not any("CROSS JOIN" in item.upper() or "笛卡尔积" in item for item in warnings):
            return self._update(
                state, "explain_sql", started, status="SUCCESS",
                detail="EXPLAIN passed", explain_result=result, error="", error_codes=[],
            )
        if any("CROSS JOIN" in item.upper() or "笛卡尔积" in item for item in warnings):
            return self._update(
                state, "explain_sql", started, status="SAFETY_REJECTED",
                detail="cartesian join rejected", explain_result=result,
                error="检测到笛卡尔积风险", error_codes=["cartesian_join"], rejected=True,
            )
        return self._update(
            state, "explain_sql", started, status="RETRYABLE_ERROR",
            detail=error, explain_result=result, error=error,
            error_codes=["explain_failed"],
        )

    async def execute_sql(self, state: NL2SQLState) -> NL2SQLState:
        started = time.perf_counter()
        if self.database is None:
            return self._update(
                state, "execute_sql", started, status="EXECUTION_FAILED",
                detail="SQL executor is not configured", error="SQL executor is not configured",
                error_codes=["execution_unavailable"],
            )
        try:
            columns, rows = await self.database.execute_query(
                state["validated_sql"], max_rows=state.get("max_rows", 500),
            )
            return self._update(
                state, "execute_sql", started, status="SUCCESS",
                detail=f"rows={len(rows)}, columns={len(columns)}",
                execution_result={"columns": columns, "rows": rows, "truncated": len(rows) >= state.get("max_rows", 500)},
            )
        except ValueError as exc:
            return self._update(
                state, "execute_sql", started, status="SAFETY_REJECTED",
                detail=str(exc), error=str(exc), error_codes=["execution_safety_rejected"], rejected=True,
            )
        except Exception as exc:
            return self._update(
                state, "execute_sql", started, status="EXECUTION_FAILED",
                detail=str(exc), error=str(exc), error_codes=["execution_failed"],
            )

    async def summarize_result(self, state: NL2SQLState) -> NL2SQLState:
        started = time.perf_counter()
        result = state.get("execution_result", {})
        summary = self.summarizer.summarize(
            result.get("columns", []), result.get("rows", []),
            truncated=bool(result.get("truncated")),
        )
        return self._update(
            state, "summarize_result", started, status="SUCCESS",
            detail="local deterministic summary", summary=summary,
        )

    async def finalize(self, state: NL2SQLState) -> NL2SQLState:
        started = time.perf_counter()
        total = round((time.perf_counter() - state.get("started_at", started)) * 1000, 2)
        status = state.get("status", "NON_RETRYABLE_ERROR")
        if status == "RETRYABLE_ERROR":
            status = "NON_RETRYABLE_ERROR"
        return self._update(
            state, "finalize", started, status=status,
            detail="workflow finished", total_latency_ms=total,
        )
