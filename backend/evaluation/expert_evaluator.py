from __future__ import annotations

import json
import time
from pathlib import Path
from typing import Protocol

from pydantic import BaseModel, Field

from backend.expert.schemas import ExpertResult


DEFAULT_EXPERT_DATASET = Path(__file__).resolve().parent / "datasets" / "expert_cases.json"


class ExpertEvaluationCase(BaseModel):
    id: str
    question: str
    expected_todos: list[str] = Field(default_factory=list)
    expected_tools: list[str] = Field(default_factory=list)
    expected_evidence: list[str] = Field(default_factory=list)
    expected_dimensions: list[str] = Field(default_factory=list)
    expected_status: str = "completed"
    scenario: str


class ExpertRunner(Protocol):
    async def run(self, case: ExpertEvaluationCase) -> ExpertResult: ...


class ExpertEvaluator:
    def __init__(self, runner: ExpertRunner, dataset: Path | str = DEFAULT_EXPERT_DATASET) -> None:
        self.runner = runner
        self.cases = [ExpertEvaluationCase.model_validate(item) for item in json.loads(
            Path(dataset).read_text(encoding="utf-8")
        )]

    async def evaluate(self) -> dict:
        details = []
        started = time.perf_counter()
        for case in self.cases:
            case_started = time.perf_counter()
            try:
                result = await self.runner.run(case)
                checks = self._checks(case, result)
                details.append({
                    "id": case.id, "question": case.question,
                    "success": all(checks.values()), "checks": checks,
                    "status": result.status, "steps": result.steps_used,
                    "tool_calls": result.tool_calls_used,
                    "replans": result.replan_count,
                    "latency_ms": round((time.perf_counter() - case_started) * 1000, 2),
                    "summary": result.insight.summary,
                })
            except Exception as exc:
                details.append({
                    "id": case.id, "question": case.question, "success": False,
                    "checks": {}, "status": "error", "steps": 0,
                    "tool_calls": 0, "replans": 0,
                    "latency_ms": round((time.perf_counter() - case_started) * 1000, 2),
                    "error": str(exc),
                })
        count = len(details)
        metric_names = (
            "plan_completeness", "tool_selection_correctness", "evidence_coverage",
            "insight_groundedness", "task_completion",
        )
        return {
            "mode": "replay_workflow_eval",
            "case_count": count,
            **{
                name: round(sum(int(item["checks"].get(name, False)) for item in details) / count, 4)
                if count else None for name in metric_names
            },
            "average_latency_ms": round((time.perf_counter() - started) * 1000 / count, 2) if count else 0,
            "average_steps": round(sum(item["steps"] for item in details) / count, 2) if count else 0,
            "average_tool_calls": round(sum(item["tool_calls"] for item in details) / count, 2) if count else 0,
            "success_count": sum(int(item["success"]) for item in details),
            "failure_count": sum(int(not item["success"]) for item in details),
            "details": details,
            "limitations": [
                "Replay 模式执行真实 ExpertDataAgent 控制器，但不调用外部 LLM 或 StarRocks",
                "DeepAgents 在线规划、EXPLAIN 和 Execution 指标在正式连接可用前为 N/A",
            ],
        }

    @staticmethod
    def _checks(case: ExpertEvaluationCase, result: ExpertResult) -> dict[str, bool]:
        todos = {item.id for item in result.plan.todos if item.status == "completed"}
        tools = {item.tool for item in result.tool_trace if item.status == "success"}
        evidence = {item.kind for item in result.insight.evidence}
        dimensions = {item.dimension for item in result.breakdowns if item.dimension != "total"}
        grounded = all(
            any(
                evidence_item.kind == "breakdown"
                and driver.dimension in evidence_item.statement
                and driver.value in evidence_item.statement
                for evidence_item in result.insight.evidence
            )
            for driver in result.insight.key_drivers
        )
        return {
            "plan_completeness": set(case.expected_todos) <= todos,
            "tool_selection_correctness": set(case.expected_tools) <= tools and not (
                {"execute_sql", "run_sql", "raw_sql", "shell"} & tools
            ),
            "evidence_coverage": set(case.expected_evidence) <= evidence,
            "insight_groundedness": grounded,
            "task_completion": result.status == case.expected_status and set(case.expected_dimensions) <= dimensions,
        }
