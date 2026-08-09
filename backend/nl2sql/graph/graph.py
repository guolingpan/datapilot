from __future__ import annotations

import time

from langgraph.graph import END, START, StateGraph

from backend.nl2sql.context_resolver import ContextResolver
from backend.nl2sql.result_summarizer import LocalResultSummarizer
from backend.nl2sql.sql_generator import SQLGenerator
from backend.nl2sql.sql_validator import SQLValidator

from .conditions import (
    after_execute,
    after_explain,
    after_generate,
    after_heal,
    after_resolve,
    after_validate,
)
from .nodes import NL2SQLGraphNodes, WorkflowDatabase
from .state import NL2SQLState


class NL2SQLWorkflow:
    """LangGraph orchestration for the governed Trusted NL2SQL pipeline."""

    def __init__(
        self,
        *,
        resolver: ContextResolver,
        generator: SQLGenerator,
        validator: SQLValidator,
        database: WorkflowDatabase | None = None,
        summarizer: LocalResultSummarizer | None = None,
    ) -> None:
        self.nodes = NL2SQLGraphNodes(
            resolver=resolver, generator=generator, validator=validator,
            database=database, summarizer=summarizer,
        )
        self.graph = self._compile()

    def _compile(self):
        graph = StateGraph(NL2SQLState)
        graph.add_node("resolve_context", self.nodes.resolve_context)
        graph.add_node("generate_sql", self.nodes.generate_sql)
        graph.add_node("validate_sql", self.nodes.validate_sql)
        graph.add_node("heal_sql", self.nodes.heal_sql)
        graph.add_node("explain_sql", self.nodes.explain_sql)
        graph.add_node("execute_sql", self.nodes.execute_sql)
        graph.add_node("summarize_result", self.nodes.summarize_result)
        graph.add_node("finalize", self.nodes.finalize)
        graph.add_edge(START, "resolve_context")
        graph.add_conditional_edges("resolve_context", after_resolve, {
            "generate": "generate_sql", "finish": "finalize",
        })
        graph.add_conditional_edges("generate_sql", after_generate, {
            "validate": "validate_sql", "finish": "finalize",
        })
        graph.add_conditional_edges("validate_sql", after_validate, {
            "heal": "heal_sql", "explain": "explain_sql", "finish": "finalize",
        })
        graph.add_conditional_edges("heal_sql", after_heal, {
            "validate": "validate_sql", "finish": "finalize",
        })
        graph.add_conditional_edges("explain_sql", after_explain, {
            "heal": "heal_sql", "execute": "execute_sql", "finish": "finalize",
        })
        graph.add_conditional_edges("execute_sql", after_execute, {
            "summarize": "summarize_result", "finish": "finalize",
        })
        graph.add_edge("summarize_result", "finalize")
        graph.add_edge("finalize", END)
        return graph.compile()

    async def run(
        self,
        question: str,
        *,
        session_id: str = "",
        user_id: str | None = None,
        messages: list[dict[str, str]] | None = None,
        max_retries: int = 1,
        max_rows: int = 500,
        enable_explain: bool = False,
        enable_execution: bool = False,
    ) -> NL2SQLState:
        if enable_execution and not enable_explain:
            raise ValueError("SQL 执行前必须启用 EXPLAIN")
        initial: NL2SQLState = {
            "question": question,
            "session_id": session_id,
            "user_id": user_id,
            "messages": list(messages or []),
            "status": "RUNNING",
            "retry_count": 0,
            "max_retries": max(0, max_retries),
            "enable_explain": enable_explain,
            "enable_execution": enable_execution,
            "max_rows": max_rows,
            "trace": [],
            "latency": {},
            "started_at": time.perf_counter(),
            "rejected": False,
        }
        return await self.graph.ainvoke(initial)
