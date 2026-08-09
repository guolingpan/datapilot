from __future__ import annotations

from .state import NL2SQLState


def after_resolve(state: NL2SQLState) -> str:
    return "finish" if state.get("status") == "SAFETY_REJECTED" else "generate"


def after_generate(state: NL2SQLState) -> str:
    return "validate" if state.get("generated_sql") else "finish"


def after_validate(state: NL2SQLState) -> str:
    status = state.get("status")
    if status == "SUCCESS":
        return "explain" if state.get("enable_explain") else "finish"
    if status == "RETRYABLE_ERROR" and state.get("retry_count", 0) < state.get("max_retries", 1):
        return "heal"
    return "finish"


def after_heal(state: NL2SQLState) -> str:
    return "validate" if state.get("generated_sql") else "finish"


def after_explain(state: NL2SQLState) -> str:
    status = state.get("status")
    if status == "SUCCESS":
        return "execute" if state.get("enable_execution") else "finish"
    if status == "RETRYABLE_ERROR" and state.get("retry_count", 0) < state.get("max_retries", 1):
        return "heal"
    return "finish"


def after_execute(state: NL2SQLState) -> str:
    return "summarize" if state.get("status") == "SUCCESS" else "finish"
