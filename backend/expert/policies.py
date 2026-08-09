from __future__ import annotations

from dataclasses import dataclass


ALLOWED_TOOLS = frozenset({
    "search_metric", "search_metadata", "search_glossary", "get_lineage",
    "get_impact_analysis", "check_freshness", "run_nl2sql", "query_metric",
    "compare_period", "drill_down",
})

# Intentionally absent: execute_sql, run_sql, shell, database.execute.
FORBIDDEN_TOOLS = frozenset({"execute_sql", "run_sql", "raw_sql", "shell", "python"})


@dataclass(frozen=True)
class ExpertGuardrails:
    max_steps: int = 12
    max_tool_calls: int = 10
    timeout_seconds: float = 90
    max_replans: int = 2

    def authorize(self, tool_name: str) -> None:
        if tool_name not in ALLOWED_TOOLS or tool_name in FORBIDDEN_TOOLS:
            raise PermissionError(f"Expert tool `{tool_name}` is not permitted")
