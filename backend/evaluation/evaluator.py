from __future__ import annotations

import time
from pathlib import Path
from typing import Any

from backend.context import DataContextService
from backend.nl2sql import NL2SQLService, get_nl2sql_service
from backend.nl2sql.sql_validator import SQLValidator

from .dataset import DEFAULT_DATASET, EvaluationCase, EvaluationDataset
from .executor import EvaluationExecutor
from .filter_evaluator import FilterEvaluator
from .metrics import (
    expected_metric_signature,
    extract_group_dimensions,
    matches_required_relationships,
    normalize_tables,
    optional_ratio,
    ratio,
    sql_matches_metric_signature,
)


def _context_snapshot(context) -> dict[str, Any]:
    return {
        "tables": [table.table_name for table in context.tables],
        "metrics": [metric.metric_key for metric in context.metrics],
        "glossary": [term.key for term in context.glossary],
        "lineage_edges": len(context.lineage),
        "warnings": list(context.warnings),
    }


class NL2SQLEvaluator:
    """Evaluate retrieval offline or the real NL2SQL generation pipeline online."""

    def __init__(
        self,
        dataset: EvaluationDataset | Path | str = DEFAULT_DATASET,
        *,
        context_service: DataContextService | None = None,
        nl2sql_service: NL2SQLService | None = None,
        validator: SQLValidator | None = None,
        executor: EvaluationExecutor | None = None,
        filter_evaluator: FilterEvaluator | None = None,
    ) -> None:
        self.dataset = dataset if isinstance(dataset, EvaluationDataset) else EvaluationDataset.load(dataset)
        self.context = context_service or DataContextService()
        self.nl2sql = nl2sql_service
        self.validator = validator or SQLValidator()
        self.executor = executor
        self.filter_evaluator = filter_evaluator or FilterEvaluator()

    def offline_context_eval(self) -> dict[str, Any]:
        """Evaluate deterministic context retrieval. Never invokes an LLM."""
        context_hits = table_hits = metric_hits = 0
        context_total = table_total = metric_total = 0
        legacy_sql_valid = legacy_sql_total = 0
        details = []
        started = time.perf_counter()

        for case in self.dataset.cases:
            case_started = time.perf_counter()
            resolved = self.context.get_context(case.question, purpose="evaluation")
            actual_tables = {table.table_name.lower() for table in resolved.tables}
            actual_metrics = {metric.metric_key for metric in resolved.metrics}
            expected_tables = {table.lower() for table in case.expected_tables}
            expected_metrics = set(case.expected_metrics)
            table_ok = not expected_tables or expected_tables <= actual_tables
            metric_ok = not expected_metrics or expected_metrics <= actual_metrics
            has_expectation = bool(expected_tables or expected_metrics)
            if expected_tables:
                table_total += 1
                table_hits += int(table_ok)
            if expected_metrics:
                metric_total += 1
                metric_hits += int(metric_ok)
            if has_expectation:
                context_total += 1
                context_hits += int(table_ok and metric_ok)

            # Backward-compatible diagnostic only; it is intentionally not an
            # advertised offline metric and never evaluates generated SQL.
            reference_valid = None
            if case.reference_sql:
                legacy_sql_total += 1
                reference_valid = self.validator.validate(case.reference_sql).valid
                legacy_sql_valid += int(reference_valid)

            details.append({
                "id": case.id,
                "question": case.question,
                "success": table_ok and metric_ok,
                "failure_reason": None if table_ok and metric_ok else "context_mismatch",
                "errors": [],
                "generated_sql": None,
                "context": _context_snapshot(resolved),
                "checks": {"context": table_ok and metric_ok, "table": table_ok, "metric": metric_ok},
                "latency_ms": round((time.perf_counter() - case_started) * 1000, 2),
            })

        elapsed_ms = (time.perf_counter() - started) * 1000
        case_count = len(self.dataset.cases)
        return {
            "mode": "offline_context_eval",
            "case_count": case_count,
            "context_recall": ratio(context_hits, context_total),
            "table_accuracy": ratio(table_hits, table_total),
            "metric_accuracy": ratio(metric_hits, metric_total),
            "filter_accuracy": None,
            "sql_valid_rate": None,
            "explain_pass_rate": None,
            "execution_success_rate": None,
            "average_latency_ms": round(elapsed_ms / case_count, 2) if case_count else 0.0,
            "success_count": sum(int(item["success"]) for item in details),
            "failure_count": sum(int(not item["success"]) for item in details),
            "details": details,
            # Compatibility for existing callers; remove after consumers move
            # to the explicit mode-specific metrics above.
            "filter_recognition": None,
            "static_sql_validation": ratio(legacy_sql_valid, legacy_sql_total),
            "note": "离线上下文评测：不调用 LLM；Generated/Executable SQL 不计分",
        }

    def run(self) -> dict[str, Any]:
        """Backward-compatible alias for the deterministic offline evaluation."""
        return self.offline_context_eval()

    async def online_generation_eval(
        self,
        *,
        enable_explain: bool = False,
        enable_execution: bool = False,
    ) -> dict[str, Any]:
        """Generate SQL through NL2SQLService and evaluate that generated SQL."""
        if (enable_explain or enable_execution) and self.executor is None:
            raise ValueError("启用 EXPLAIN/执行评测时必须提供 EvaluationExecutor")
        service = self.nl2sql or get_nl2sql_service()
        cases = [case for case in self.dataset.cases if case.online_enabled]
        counters = {key: 0 for key in (
            "context", "table", "metric", "filter", "dimension", "relationship", "valid",
            "explain", "execution", "refusal",
        )}
        totals = {key: 0 for key in counters}
        details: list[dict[str, Any]] = []
        started = time.perf_counter()

        for case in cases:
            detail = await self._evaluate_generated_case(
                case, service, enable_explain=enable_explain, enable_execution=enable_execution,
            )
            details.append(detail)
            for key, value in detail["checks"].items():
                if value is not None:
                    totals[key] += 1
                    counters[key] += int(value)

        elapsed_ms = (time.perf_counter() - started) * 1000
        case_count = len(cases)
        return {
            "mode": "online_generation_eval",
            "case_count": case_count,
            "context_recall": optional_ratio(counters["context"], totals["context"]),
            "table_accuracy": optional_ratio(counters["table"], totals["table"]),
            "metric_accuracy": optional_ratio(counters["metric"], totals["metric"]),
            "filter_accuracy": optional_ratio(counters["filter"], totals["filter"]),
            "dimension_accuracy": optional_ratio(counters["dimension"], totals["dimension"]),
            "relationship_accuracy": optional_ratio(counters["relationship"], totals["relationship"]),
            "sql_valid_rate": optional_ratio(counters["valid"], totals["valid"]),
            "explain_pass_rate": optional_ratio(counters["explain"], totals["explain"]),
            "execution_success_rate": optional_ratio(counters["execution"], totals["execution"]),
            "rejection_accuracy": optional_ratio(counters["refusal"], totals["refusal"]),
            "average_latency_ms": round(elapsed_ms / case_count, 2) if case_count else 0.0,
            "success_count": sum(int(item["success"]) for item in details),
            "failure_count": sum(int(not item["success"]) for item in details),
            "details": details,
            "database_checks": {"explain_enabled": enable_explain, "execution_enabled": enable_execution},
        }

    async def _evaluate_generated_case(
        self,
        case: EvaluationCase,
        service: NL2SQLService,
        *,
        enable_explain: bool,
        enable_execution: bool,
    ) -> dict[str, Any]:
        started = time.perf_counter()
        generated_sql = None
        context = None
        failure_reason = None
        checks: dict[str, bool | None] = {
            "context": None, "table": None, "metric": None, "filter": None,
            "dimension": None, "relationship": None, "valid": None, "explain": None, "execution": None,
            "refusal": None,
        }
        errors: list[str] = []
        filter_details = {
            "matched_filters": [], "missing_filters": [], "wrong_filters": [],
        }
        try:
            candidate = await service.generate(case.question)
            generated_sql = candidate.sql
            context = candidate.context
            actual_context_tables = {table.table_name.lower() for table in context.tables}
            actual_context_metrics = {metric.metric_key for metric in context.metrics}
            expected_tables = {table.lower() for table in case.expected_tables}
            expected_metrics = set(case.expected_metrics)
            checks["context"] = (
                (not expected_tables or expected_tables <= actual_context_tables)
                and (not expected_metrics or expected_metrics <= actual_context_metrics)
            ) if expected_tables or expected_metrics else None
            # A refusal case is evaluated on context availability plus the
            # deterministic refusal itself. A correct explanatory comment is
            # not expected to reference tables, metrics, filters or GROUP BY.
            if not case.expected_rejection:
                checks["table"] = normalize_tables(generated_sql) == expected_tables if expected_tables else None
                columns, functions = expected_metric_signature(context, expected_metrics)
                checks["metric"] = sql_matches_metric_signature(
                    generated_sql, columns, functions,
                ) if expected_metrics else None
                if case.expected_filters:
                    filter_result = self.filter_evaluator.evaluate(generated_sql, case.expected_filters)
                    checks["filter"] = filter_result.passed
                    filter_details = {
                        "matched_filters": filter_result.matched_filters,
                        "missing_filters": filter_result.missing_filters,
                        "wrong_filters": filter_result.wrong_filters,
                    }
                    if filter_result.parse_error:
                        errors.append(f"FILTER_PARSE: {filter_result.parse_error}")
                if case.expected_dimensions:
                    checks["dimension"] = (
                        extract_group_dimensions(generated_sql)
                        == {dimension.lower() for dimension in case.expected_dimensions}
                    )
                if case.required_relationships:
                    checks["relationship"] = matches_required_relationships(
                        generated_sql, case.required_relationships,
                    )

            # Re-run the shared validator so evaluation remains correct even if
            # a custom service implementation returns a stale candidate result.
            validation = self.validator.validate(generated_sql)
            checks["refusal"] = not validation.valid if case.expected_rejection else None
            checks["valid"] = None if case.expected_rejection else validation.valid
            errors.extend(issue.message for issue in validation.issues if issue.level == "error")
            if validation.valid and enable_explain and self.executor:
                checks["explain"], error = await self.executor.explain(generated_sql)
                if error:
                    errors.append(f"EXPLAIN: {error}")
            if validation.valid and enable_execution and self.executor:
                # Execution is independent from EXPLAIN so both rates retain
                # their own denominators and failure details.
                checks["execution"], error = await self.executor.execute(generated_sql)
                if error:
                    errors.append(f"EXECUTION: {error}")
        except Exception as exc:
            # Infrastructure/LLM failures are not a valid business refusal.
            # A rejection only passes when the system actually returns SQL and
            # the shared validator rejects it for a deterministic reason.
            checks["refusal"] = False if case.expected_rejection else None
            failure_reason = f"generation_error: {exc}"
            errors.append(str(exc))

        required = [checks[key] for key in (
            "context", "table", "metric", "filter", "dimension", "relationship", "valid", "refusal",
        ) if checks[key] is not None]
        if enable_explain and checks["valid"]:
            required.append(checks["explain"])
        if enable_execution and checks["valid"]:
            required.append(checks["execution"])
        success = bool(required) and all(value is True for value in required) and not failure_reason
        if not success and failure_reason is None:
            failed_checks = [key for key, value in checks.items() if value is False]
            failure_reason = "failed_checks: " + ", ".join(failed_checks)
        return {
            "id": case.id,
            "question": case.question,
            "notes": case.notes,
            "success": success,
            "failure_reason": failure_reason,
            "errors": errors,
            "generated_sql": generated_sql,
            "context": _context_snapshot(context) if context is not None else None,
            "checks": checks,
            **filter_details,
            "latency_ms": round((time.perf_counter() - started) * 1000, 2),
        }
