import pytest

from backend.evaluation.expert_evaluator import ExpertEvaluator
from backend.evaluation.expert_replay import ReplayExpertRunner


@pytest.mark.asyncio
async def test_expert_replay_evaluation_runs_real_controller():
    report = await ExpertEvaluator(ReplayExpertRunner()).evaluate()
    assert report["mode"] == "replay_workflow_eval"
    assert report["case_count"] == 6
    assert report["success_count"] + report["failure_count"] == 6
    assert report["average_steps"] > 0
    assert report["average_tool_calls"] > 0
    assert all("checks" in item and item["steps"] >= 0 for item in report["details"])
    assert any("不调用外部 LLM" in item for item in report["limitations"])
