from __future__ import annotations

import json
from pathlib import Path

from backend.context import DataContextService
from backend.nl2sql.sql_validator import SQLValidator

from .metrics import ratio


DEFAULT_DATASET = Path(__file__).resolve().parent / "datasets" / "nl2sql_cases.json"


class NL2SQLEvaluator:
    def __init__(self, dataset: Path = DEFAULT_DATASET) -> None:
        self.cases = json.loads(dataset.read_text(encoding="utf-8"))
        self.context = DataContextService()
        self.validator = SQLValidator()

    def run(self) -> dict:
        table_hits = metric_hits = filter_hits = context_hits = sql_valid = 0
        table_total = metric_total = filter_total = sql_total = 0
        details = []
        for case in self.cases:
            resolved = self.context.get_context(case["question"], purpose="evaluation")
            actual_tables = {table.table_name for table in resolved.tables}
            actual_metrics = {metric.metric_key for metric in resolved.metrics}
            expected_tables = set(case.get("expected_tables", []))
            expected_metrics = set(case.get("expected_metrics", []))
            table_ok = not expected_tables or expected_tables <= actual_tables
            metric_ok = not expected_metrics or expected_metrics <= actual_metrics
            if expected_tables:
                table_total += 1
                table_hits += int(table_ok)
            if expected_metrics:
                metric_total += 1
                metric_hits += int(metric_ok)
            expected_terms = [str(value).lower() for value in case.get("expected_filters", {}).values()]
            filter_ok = all(term in case["question"].lower() for term in expected_terms)
            if expected_terms:
                filter_total += 1
                filter_hits += int(filter_ok)
            validation = None
            if case.get("reference_sql"):
                sql_total += 1
                validation = self.validator.validate(case["reference_sql"])
                sql_valid += int(validation.valid)
            context_ok = table_ok and metric_ok
            context_hits += int(context_ok)
            details.append({
                "id": case["id"], "context_ok": context_ok,
                "table_ok": table_ok, "metric_ok": metric_ok, "filter_ok": filter_ok,
                "sql_valid": validation.valid if validation else None,
                "warnings": resolved.warnings,
            })
        total = len(self.cases)
        return {
            "case_count": total,
            "context_recall": ratio(context_hits, total),
            "table_accuracy": ratio(table_hits, table_total),
            "metric_accuracy": ratio(metric_hits, metric_total),
            "filter_recognition": ratio(filter_hits, filter_total),
            "static_sql_validation": ratio(sql_valid, sql_total),
            "note": "未连接 Doris，Executable SQL 不计分",
            "details": details,
        }
